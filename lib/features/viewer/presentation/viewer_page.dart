import 'dart:async';

import 'package:detium/features/viewer/presentation/widgets/annotations_overlay.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../../core/platform/app_platform.dart';
import '../../../core/widgets/blocking_wait_overlay.dart';
import '../../../core/widgets/floating_message.dart';
import '../../../core/widgets/waiting_messages.dart';
import '../../../mobile/annotations/mobile_annotations_overlay.dart';
import '../../markings/domain/marking_overlay.dart';
import '../data/pdf_file_picker.dart';
import '../domain/overlay_appearance.dart';
import '../domain/pdf_engine.dart';
import '../domain/pdf_selection.dart';
import '../domain/pdf_tool.dart';
import '../domain/performance/performance_metric.dart';
import '../domain/selection/selection_markup.dart';
import 'widgets/viewer_performance_overlay.dart';
import 'input/keyboard_zoom.dart';
import 'pdf_engine_provider.dart';
import 'render/pdf_render_view.dart';
import 'performance/performance_monitor.dart';
import 'selection/pdf_selection_controller.dart';
import 'widgets/toolbar_overlay.dart';
import 'widgets/viewer_app_bar.dart';

typedef DocumentOpenedCallback = void Function(
  String path,
  String name,
  int pageCount,
  int pageNumber,
);

typedef ReadingProgressCallback = void Function(
  String path,
  int pageNumber,
  int pageCount,
);

/// Monta o painel lateral direito de anotações com o documento atual.
///
/// A composição fica em `app/`: o leitor só conhece este contrato genérico e
/// não importa a feature de anotações.
typedef AnnotationsPanelBuilder = Widget Function(
  BuildContext context,
  String? documentPath,
  ValueChanged<int> onGoToPage,
);

/// Pede ao app para nomear e salvar o texto selecionado como anotação.
typedef AnnotateSelectionCallback = Future<void> Function(
  BuildContext context,
  String documentPath,
  String documentName,
  SelectionMarkup selection,
);

/// Pede ao app para salvar uma marcação livre da seleção atual.
typedef FreeMarkingCallback = Future<void> Function(
  BuildContext context,
  String documentPath,
  String documentName,
  SelectionMarkup selection,
);

class PdfViewerPage extends StatefulWidget {
  const PdfViewerPage({
    super.key,
    required this.initialSelection,
    this.initialPage = 1,
    this.pickPdf,
    this.onDocumentOpened,
    this.onProgressChanged,
    this.annotationsPanelBuilder,
    this.onAnnotateSelection,
    this.markingsListenable,
    this.markingsOverlayBuilder,
    this.onFreeMarking,
    this.startWithSelection = false,
    this.openAnnotationsOnStart = false,
    this.onOpenViewerSettings,
    this.performanceConfig,
    this.mouseScrollAmount,
    this.contextMenuFollowsPdf,
    this.overlayAppearance,
  });

  /// PDF já selecionado e validado que será aberto ao entrar no leitor.
  final PdfSelectionSuccess initialSelection;
  final int initialPage;

  /// Seletor usado pelo botão "Abrir PDF" (injetável em testes).
  final PdfPicker? pickPdf;

  /// Chamado quando um documento local termina de carregar.
  final DocumentOpenedCallback? onDocumentOpened;

  /// Chamado com a página atual (com debounce) enquanto o usuário lê.
  final ReadingProgressCallback? onProgressChanged;

  /// Constrói o painel lateral direito de anotações (injetado pelo app).
  final AnnotationsPanelBuilder? annotationsPanelBuilder;

  /// Salva uma anotação a partir do texto selecionado (injetado pelo app).
  final AnnotateSelectionCallback? onAnnotateSelection;

  /// Notifica o renderizador quando as marcações mudam.
  final Listenable? markingsListenable;

  /// Converte as marcações do documento para o formato de pintura.
  final MarkingOverlayBuilder? markingsOverlayBuilder;

  /// Salva uma marcação livre a partir da seleção (injetado pelo app).
  final FreeMarkingCallback? onFreeMarking;

  /// Abre o documento com a ferramenta de seleção de texto ativa.
  final bool startWithSelection;

  /// Abre o painel lateral de anotações junto com o documento.
  final bool openAnnotationsOnStart;

  /// Abre a tela de configurações do visualizador (injetado pelo app).
  final VoidCallback? onOpenViewerSettings;

  /// Configuração viva do painel de desempenho; quando nula, fica desligado.
  final ValueListenable<PerformanceMetricsConfig>? performanceConfig;

  /// Quantidade de rolagem por evento da roda do mouse (veja pdfrx
  /// `scrollByMouseWheel`). Quando nula, usa o padrão.
  final ValueListenable<double>? mouseScrollAmount;

  /// Quando verdadeiro, o menu de contexto acompanha a posição do PDF ao
  /// rolar/arrastar; quando falso, permanece fixo na tela.
  final ValueListenable<bool>? contextMenuFollowsPdf;

  /// Aparência viva do fundo das camadas flutuantes (barra, painel de
  /// desempenho e menu de seleção), com opacidade e desfoque. Quando nula, usa
  /// a aparência padrão.
  final ValueListenable<ViewerOverlayAppearance>? overlayAppearance;

  @override
  State<PdfViewerPage> createState() => _PdfViewerPageState();
}

class _PdfViewerPageState extends State<PdfViewerPage> {
  ValueListenable<ViewerOverlayAppearance> get _overlayAppearance =>
      widget.overlayAppearance ??
      const AlwaysStoppedAnimation(ViewerOverlayAppearance());

  static const Duration _progressDebounce = Duration(milliseconds: 400);
  static const double _annotationsPanelWidth = 360;

  final PdfEngine _pdfEngine = PdfEngine();
  final ValueNotifier<bool> _isAnnotationsOpen = ValueNotifier<bool>(false);
  late final PdfSelectionController _selectionController;
  PerformanceMonitor? _performanceMonitor;
  PerformanceMetricsConfig? _activePerformanceConfig;
  int _handledRevision = -1;
  int _lastReportedPage = 1;
  Timer? _progressTimer;
  String? _pendingPath;
  int _pendingPage = 1;
  int _pendingPageCount = 0;
  bool _isSelectingPdf = false;

  PdfPicker get _pickPdf => widget.pickPdf ?? pickValidatedPdf;

  @override
  void initState() {
    super.initState();
    _selectionController = PdfSelectionController(
      engine: _pdfEngine,
      onMessage: _showMessage,
    );

    if (widget.startWithSelection) {
      _pdfEngine.setTool(PdfTool.selection);
    }
    if (widget.openAnnotationsOnStart) {
      _isAnnotationsOpen.value = true;
    }
    widget.performanceConfig?.addListener(_onPerformanceConfigChanged);
    _syncPerformanceMonitor();
    _pdfEngine.addListener(_onEngineChanged);
    unawaited(
      _pdfEngine.loadSelection(
        widget.initialSelection,
        initialPage: widget.initialPage,
      ),
    );
  }

  void _onPerformanceConfigChanged() {
    _syncPerformanceMonitor();
    if (mounted) setState(() {});
  }

  /// Cria/recria o monitor quando a configuração de depuração muda.
  void _syncPerformanceMonitor() {
    final listenable = widget.performanceConfig;
    final config = listenable?.value ?? const PerformanceMetricsConfig();
    if (_activePerformanceConfig == config && _performanceMonitor != null) {
      return;
    }
    _performanceMonitor?.dispose();
    _performanceMonitor = config.enabled
        ? PerformanceMonitor(engine: _pdfEngine, config: config)
        : null;
    _activePerformanceConfig = config;
  }

  void _showMessage(String message) {
    if (!mounted) return;
    showFloatingMessage(context, message);
  }

  /// Bloqueia o app enquanto escolhe e valida outro PDF; só troca o documento
  /// atual depois que o novo arquivo passou nas verificações.
  Future<void> _pickAnotherDocument() async {
    if (_isSelectingPdf) return;
    setState(() => _isSelectingPdf = true);
    try {
      final result = await _pickPdf();
      if (!mounted) return;
      switch (result) {
        case PdfSelectionCancelled():
          break;
        case PdfSelectionFailure(:final message):
          _showMessage(message);
        case PdfSelectionSuccess():
          _flushProgress();
          final opened = await _pdfEngine.loadSelection(result);
          if (!mounted) return;
          if (!opened) {
            _showMessage(
              _pdfEngine.loadError ?? 'Não foi possível abrir o PDF.',
            );
          }
      }
    } finally {
      if (mounted) setState(() => _isSelectingPdf = false);
    }
  }

  void _flushProgress() {
    _progressTimer?.cancel();
    _progressTimer = null;
    final path = _pendingPath;
    if (path == null) return;
    final page = _pendingPage;
    final pageCount = _pendingPageCount;
    _pendingPath = null;
    widget.onProgressChanged?.call(path, page, pageCount);
  }

  void _onEngineChanged() {
    final engine = _pdfEngine;
    if (!engine.isDocumentReady) return;

    final path = engine.pdfFile?.path;
    if (path == null) return;

    final name = engine.archiveName ?? p.basename(path);
    final pageCount = engine.pageCount;

    if (engine.documentRevision != _handledRevision) {
      _flushProgress();
      _handledRevision = engine.documentRevision;
      _lastReportedPage = engine.pageNumber;
      widget.onDocumentOpened?.call(path, name, pageCount, engine.pageNumber);
      return;
    }

    if (engine.pageNumber == _lastReportedPage) return;
    _lastReportedPage = engine.pageNumber;
    _pendingPath = path;
    _pendingPage = engine.pageNumber;
    _pendingPageCount = pageCount;
    _progressTimer?.cancel();
    _progressTimer = Timer(_progressDebounce, _flushProgress);
  }

  /// Chave estável do documento atual para filtrar/gravar anotações.
  String? _currentDocumentId() => _pdfEngine.pdfFile?.path;

  String _currentDocumentName(String documentPath) {
    return _pdfEngine.archiveName ??
        (documentPath.isEmpty ? 'Documento' : p.basename(documentPath));
  }

  Future<void> _handleAnnotateSelection(SelectionMarkup selection) async {
    final callback = widget.onAnnotateSelection;
    if (callback == null) return;
    final documentPath = _currentDocumentId();
    if (documentPath == null) return;
    await callback(
      context,
      documentPath,
      _currentDocumentName(documentPath),
      selection,
    );
  }

  Future<void> _handleFreeMarking(SelectionMarkup selection) async {
    final callback = widget.onFreeMarking;
    if (callback == null) return;
    final documentPath = _currentDocumentId();
    if (documentPath == null) return;
    await callback(
      context,
      documentPath,
      _currentDocumentName(documentPath),
      selection,
    );
  }

  /// Aciona o botão de marcação da barra flutuante sobre a seleção atual.
  Future<void> _markSelectionFromToolbar() async {
    final selection = _selectionController;
    final markup = await selection.selectedMarkup();
    if (!mounted) return;
    if (markup == null) {
      _showMessage('Selecione um texto para marcar.');
      return;
    }
    await _handleFreeMarking(markup);
  }

  void _toggleAnnotations() {
    _isAnnotationsOpen.value = !_isAnnotationsOpen.value;
  }

  void _closeAnnotations() {
    _isAnnotationsOpen.value = false;
  }

  void _goToAnnotationPage(int page) {
    _closeAnnotations();
    _pdfEngine.goToPage(page);
  }

  @override
  void dispose() {
    _flushProgress();
    widget.performanceConfig?.removeListener(_onPerformanceConfigChanged);
    _performanceMonitor?.dispose();
    _isAnnotationsOpen.dispose();
    _pdfEngine.removeListener(_onEngineChanged);
    _selectionController.dispose();
    _pdfEngine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = isMobilePlatform;
    return PdfEngineProvider(
      engine: _pdfEngine,
      child: PopScope(
        canPop: !_isSelectingPdf,
        child: Stack(
          children: [
            ExcludeFocus(
              excluding: _isSelectingPdf,
              child: AbsorbPointer(
                absorbing: _isSelectingPdf,
                child: Focus(
                  canRequestFocus: false,
                  skipTraversal: true,
                  onKeyEvent: (node, event) {
                    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
                      return KeyEventResult.ignored;
                    }
                    return handleZoomShortcut(_pdfEngine, event.logicalKey)
                        ? KeyEventResult.handled
                        : KeyEventResult.ignored;
                  },
                  child: Scaffold(
                    appBar: ViewerAppBar(
                      engine: _pdfEngine,
                      annotationsOpen: _isAnnotationsOpen,
                      onToggleAnnotations: _toggleAnnotations,
                      onOpenSettings: widget.onOpenViewerSettings,
                    ),
                    body: SafeArea(
                      top: false,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: RepaintBoundary(
                              child: PdfRenderView(
                                engine: _pdfEngine,
                                onSelectPdf: () {
                                  unawaited(_pickAnotherDocument());
                                },
                                selectionController: _selectionController,
                                onAnnotateSelection:
                                    widget.onAnnotateSelection == null
                                    ? null
                                    : _handleAnnotateSelection,
                                onFreeMarking: widget.onFreeMarking == null
                                    ? null
                                    : _handleFreeMarking,
                                markingsListenable: widget.markingsListenable,
                                markingsOverlayBuilder:
                                    widget.markingsOverlayBuilder,
                                mouseScrollAmount: widget.mouseScrollAmount,
                                contextMenuFollowsPdf:
                                    widget.contextMenuFollowsPdf,
                                overlayAppearance: widget.overlayAppearance,
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child:
                                ValueListenableBuilder<ViewerOverlayAppearance>(
                                  valueListenable: _overlayAppearance,
                                  builder: (context, appearance, _) =>
                                      ToolbarOverlay(
                                        engine: _pdfEngine,
                                        opacity: appearance.toolbarOpacity,
                                        blur: appearance.toolbarBlur,
                                        onMarkSelection:
                                            widget.onFreeMarking == null
                                            ? null
                                            : () => unawaited(
                                                _markSelectionFromToolbar(),
                                              ),
                                      ),
                                ),
                          ),
                          if (_performanceMonitor != null)
                            ViewerPerformanceOverlay(
                              metrics: _performanceMonitor!,
                              isAnnotationsOpen: _isAnnotationsOpen,
                              hasAnnotationsPanel:
                                  widget.annotationsPanelBuilder != null,
                              overlayAppearance: _overlayAppearance,
                              annotationsPanelWidth: isMobile
                                  ? 0
                                  : _annotationsPanelWidth,
                            ),
                          if (isMobile)
                            MobileAnnotationsOverlay(
                              engine: _pdfEngine,
                              isOpen: _isAnnotationsOpen,
                              panelBuilder: widget.annotationsPanelBuilder,
                              documentPath: _currentDocumentId,
                              onGoToPage: _goToAnnotationPage,
                              onClose: _closeAnnotations,
                            )
                          else
                            AnnotationsOverlay(
                              engine: _pdfEngine,
                              isOpen: _isAnnotationsOpen,
                              panelBuilder: widget.annotationsPanelBuilder,
                              documentPath: _currentDocumentId,
                              onGoToPage: _goToAnnotationPage,
                              width: _annotationsPanelWidth,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_isSelectingPdf)
              const Positioned.fill(
                child: BlockingWaitOverlay(message: waitingPdfSelectionMessage),
              ),
          ],
        ),
      ),
      // AppBar e barra flutuante escutam a engine separadamente (ver widgets)
      // para que notificações de página/zoom não reconstruam o viewer.
    );
  }
}
