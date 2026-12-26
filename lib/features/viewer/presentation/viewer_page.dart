import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:pdfrx/pdfrx.dart' show PdfRect;

import '../../drawing/domain/drawing_bar_side.dart';
import '../../drawing/domain/drawing_controller.dart';
import '../../../core/widgets/floating_message.dart';
import '../../markings/domain/marking.dart';
import '../../markings/domain/marking_overlay.dart';
import '../data/pdf_file_picker.dart';
import '../domain/overlay_appearance.dart';
import '../domain/pdf_engine.dart';
import '../domain/pdf_navigation_target.dart';
import '../domain/pdf_selection.dart';
import '../domain/pdf_tool.dart';
import '../domain/performance/performance_metric.dart';
import '../domain/selection/selection_markup.dart';
import '../domain/selection_handle_shape.dart';
import 'performance/performance_monitor.dart';
import 'selection/pdf_selection_controller.dart';
import 'widgets/markings_management_overlay.dart';
import 'widgets/viewer_page_content.dart';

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
  PdfNavigationCallback onNavigate,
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

/// Pede ao app para alternar uma marcação convencional da seleção atual.
///
/// Sem [pickColor], usa a cor padrão configurada no visualizador.
typedef ConventionalMarkingCallback = Future<void> Function(
  BuildContext context,
  String documentPath,
  String documentName,
  SelectionMarkup selection, {
  Future<MarkingColor?> Function()? pickColor,
});

class PdfViewerPage extends StatefulWidget {
  const PdfViewerPage({
    super.key,
    required this.initialSelection,
    this.initialPage = 1,
    this.pickPdf,
    this.onDocumentOpened,
    this.onProgressChanged,
    this.annotationsPanelBuilder,
    this.drawingController,
    this.markingsManagementPanelBuilder,
    this.onAnnotateSelection,
    this.markingsListenable,
    this.markingsOverlayBuilder,
    this.onFreeMarking,
    this.onConventionalMarking,
    this.chooseColorBeforeMarking,
    this.startWithSelection = false,
    this.openAnnotationsOnStart = false,
    this.onOpenViewerSettings,
    this.performanceConfig,
    this.mouseScrollAmount,
    this.contextMenuFollowsPdf,
    this.overlayAppearance,
    this.selectionHandleShape,
    this.drawingBarSide,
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

  /// Desenho sobre o PDF; nulo esconde a ferramenta.
  final DrawingController? drawingController;

  /// Constrói o painel de gerenciamento das marcações do documento atual.
  final MarkingsManagementPanelBuilder? markingsManagementPanelBuilder;

  /// Salva uma anotação a partir do texto selecionado (injetado pelo app).
  final AnnotateSelectionCallback? onAnnotateSelection;

  /// Notifica o renderizador quando as marcações mudam.
  final Listenable? markingsListenable;

  /// Converte as marcações do documento para o formato de pintura.
  final MarkingOverlayBuilder? markingsOverlayBuilder;

  /// Salva uma marcação livre a partir da seleção (injetado pelo app).
  final FreeMarkingCallback? onFreeMarking;

  /// Salva uma marcação convencional, com cor escolhida quando habilitado.
  final ConventionalMarkingCallback? onConventionalMarking;

  /// Quando verdadeiro, apresenta as opções de cor antes de marcar.
  final ValueListenable<bool>? chooseColorBeforeMarking;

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

  /// Formato das alças de seleção no mobile; ignorado no desktop.
  final ValueListenable<PdfSelectionHandleShape>? selectionHandleShape;

  /// Lado da barra vertical de pintura no mobile; ignorado no desktop.
  final ValueListenable<DrawingBarSide>? drawingBarSide;

  @override
  State<PdfViewerPage> createState() => _PdfViewerPageState();
}

class _PdfViewerPageState extends State<PdfViewerPage> {
  static const Duration _progressDebounce = Duration(milliseconds: 400);

  final PdfEngine _pdfEngine = PdfEngine();
  final ValueNotifier<bool> _isAnnotationsOpen = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _isMarkingsOpen = ValueNotifier<bool>(false);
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

  Future<void> _handleConventionalMarking(
    SelectionMarkup selection, {
    Future<MarkingColor?> Function()? pickColor,
  }) async {
    final callback = widget.onConventionalMarking;
    if (callback == null) return;
    final documentPath = _currentDocumentId();
    if (documentPath == null) return;
    await callback(
      context,
      documentPath,
      _currentDocumentName(documentPath),
      selection,
      pickColor: pickColor,
    );
  }

  /// Botão da AppBar: fecha o painel em qualquer categoria, ou o abre nas
  /// anotações.
  void _toggleAnnotations() {
    final isOpen = _isAnnotationsOpen.value || _isMarkingsOpen.value;
    _isMarkingsOpen.value = false;
    _isAnnotationsOpen.value = !isOpen;
  }

  void _showAnnotations() {
    _isMarkingsOpen.value = false;
    _isAnnotationsOpen.value = true;
  }

  void _closeAnnotations() {
    _isAnnotationsOpen.value = false;
  }

  void _showMarkings() {
    _isAnnotationsOpen.value = false;
    _isMarkingsOpen.value = true;
  }

  void _closeMarkings() {
    _isMarkingsOpen.value = false;
  }

  /// Fecha o painel aberto e leva o leitor à página ou ao começo do trecho.
  /// Sem geometria salva, vai apenas até a página.
  void _navigateTo(int page, [PdfRect? area]) {
    _closeAnnotations();
    _closeMarkings();
    if (area == null) {
      _pdfEngine.goToPage(page);
      return;
    }
    _pdfEngine.goToArea(page, area);
  }

  @override
  void dispose() {
    _flushProgress();
    widget.performanceConfig?.removeListener(_onPerformanceConfigChanged);
    _performanceMonitor?.dispose();
    _isAnnotationsOpen.dispose();
    _isMarkingsOpen.dispose();
    _pdfEngine.removeListener(_onEngineChanged);
    _selectionController.dispose();
    _pdfEngine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ViewerPageContent(
      engine: _pdfEngine,
      selectionController: _selectionController,
      isSelectingPdf: _isSelectingPdf,
      annotationsOpen: _isAnnotationsOpen,
      markingsOpen: _isMarkingsOpen,
      markingsManagementPanelBuilder: widget.markingsManagementPanelBuilder,
      performanceMonitor: _performanceMonitor,
      overlayAppearance: widget.overlayAppearance,
      annotationsPanelBuilder: widget.annotationsPanelBuilder,
      drawingController: widget.drawingController,
      onToggleAnnotations: _toggleAnnotations,
      onCloseAnnotations: _closeAnnotations,
      onShowAnnotations: _showAnnotations,
      onShowMarkings: widget.markingsManagementPanelBuilder == null
          ? null
          : _showMarkings,
      onCloseMarkings: _closeMarkings,
      onNavigate: _navigateTo,
      onSelectPdf: () {
        unawaited(_pickAnotherDocument());
      },
      onAnnotateSelection: widget.onAnnotateSelection == null
          ? null
          : _handleAnnotateSelection,
      onFreeMarking: widget.onFreeMarking == null ? null : _handleFreeMarking,
      onConventionalMarking: widget.onConventionalMarking == null
          ? null
          : _handleConventionalMarking,
      chooseColorBeforeMarking: widget.chooseColorBeforeMarking,
      markingsListenable: widget.markingsListenable,
      markingsOverlayBuilder: widget.markingsOverlayBuilder,
      mouseScrollAmount: widget.mouseScrollAmount,
      contextMenuFollowsPdf: widget.contextMenuFollowsPdf,
      selectionHandleShape: widget.selectionHandleShape,
      drawingBarSide: widget.drawingBarSide,
      onOpenSettings: widget.onOpenViewerSettings,
    );
  }
}
