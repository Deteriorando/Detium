import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../../core/widgets/blocking_wait_overlay.dart';
import '../../../core/widgets/waiting_messages.dart';
import '../data/pdf_file_picker.dart';
import '../domain/pdf_engine.dart';
import '../domain/pdf_selection.dart';
import 'keyboard_zoom.dart';
import 'pdf_engine_provider.dart';
import 'pdf_render_view.dart';
import 'widgets/floating_toolbar.dart';

typedef DocumentOpenedCallback =
    void Function(String path, String name, int pageCount, int pageNumber);

typedef ReadingProgressCallback =
    void Function(String path, int pageNumber, int pageCount);

/// Monta o painel lateral direito de anotações com o documento atual.
///
/// A composição fica em `app/`: o leitor só conhece este contrato genérico e
/// não importa a feature de anotações.
typedef AnnotationsPanelBuilder =
    Widget Function(
      BuildContext context,
      String? documentPath,
      ValueChanged<int> onGoToPage,
    );

/// Pede ao app para nomear e salvar o texto selecionado como anotação.
typedef AnnotateSelectionCallback =
    Future<void> Function(
      BuildContext context,
      String documentPath,
      String documentName,
      int page,
      String text,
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

  @override
  State<PdfViewerPage> createState() => _PdfViewerPageState();
}

class _PdfViewerPageState extends State<PdfViewerPage> {
  static const Duration _progressDebounce = Duration(milliseconds: 400);

  final PdfEngine _pdfEngine = PdfEngine();
  final ValueNotifier<bool> _isAnnotationsOpen = ValueNotifier<bool>(false);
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
    _pdfEngine.addListener(_onEngineChanged);
    unawaited(
      _pdfEngine.loadSelection(
        widget.initialSelection,
        initialPage: widget.initialPage,
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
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
  String? _currentDocumentId() {
    final file = _pdfEngine.pdfFile;
    if (file != null) return file.path;
    final name = _pdfEngine.archiveName;
    if (name != null && name.isNotEmpty) return 'memoria:$name';
    return null;
  }

  Future<void> _handleAnnotateSelection(String text) async {
    final callback = widget.onAnnotateSelection;
    if (callback == null) return;
    final documentPath = _currentDocumentId();
    if (documentPath == null) return;
    final documentName =
        _pdfEngine.archiveName ??
        (documentPath.isEmpty ? 'Documento' : p.basename(documentPath));
    await callback(
      context,
      documentPath,
      documentName,
      _pdfEngine.pageNumber,
      text,
    );
  }

  void _toggleAnnotations() {
    _isAnnotationsOpen.value = !_isAnnotationsOpen.value;
  }

  void _goToAnnotationPage(int page) {
    _isAnnotationsOpen.value = false;
    _pdfEngine.goToPage(page);
  }

  @override
  void dispose() {
    _flushProgress();
    _isAnnotationsOpen.dispose();
    _pdfEngine.removeListener(_onEngineChanged);
    _pdfEngine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                    appBar: _ViewerAppBar(
                      engine: _pdfEngine,
                      annotationsOpen: _isAnnotationsOpen,
                      onToggleAnnotations: _toggleAnnotations,
                    ),
                    body: Stack(
                      children: [
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: PdfRenderView(
                              engine: _pdfEngine,
                              onSelectPdf: () {
                                unawaited(_pickAnotherDocument());
                              },
                              onAnnotateSelection:
                                  widget.onAnnotateSelection == null
                                  ? null
                                  : _handleAnnotateSelection,
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: _ToolbarOverlay(engine: _pdfEngine),
                        ),
                        Positioned(
                          top: 0,
                          right: 0,
                          bottom: 0,
                          child: ListenableBuilder(
                            listenable: _isAnnotationsOpen,
                            builder: (context, _) {
                              final builder = widget.annotationsPanelBuilder;
                              if (!_isAnnotationsOpen.value || builder == null) {
                                return const SizedBox.shrink();
                              }
                              return SizedBox(
                                width: 360,
                                child: ListenableBuilder(
                                  listenable: _pdfEngine,
                                  builder: (context, _) {
                                    return builder(
                                      context,
                                      _currentDocumentId(),
                                      _goToAnnotationPage,
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                        ),
                      ],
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

/// AppBar que acompanha apenas o nome do arquivo aberto.
class _ViewerAppBar extends StatelessWidget implements PreferredSizeWidget {
  final PdfEngine engine;
  final ValueNotifier<bool> annotationsOpen;
  final VoidCallback? onToggleAnnotations;

  const _ViewerAppBar({
    required this.engine,
    required this.annotationsOpen,
    this.onToggleAnnotations,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: engine,
      builder: (context, _) {
        return ListenableBuilder(
          listenable: annotationsOpen,
          builder: (context, _) {
            final isOpen = annotationsOpen.value;
            return AppBar(
              title: Text(engine.archiveName ?? "Detium"),
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: IconButton(
                    key: const ValueKey('toggle-annotations'),
                    tooltip: 'Anotações',
                    icon: const Icon(Icons.edit),
                    isSelected: isOpen,
                    style: IconButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                      backgroundColor: isOpen
                          ? Colors.white.withValues(alpha: 0.22)
                          : null,
                    ),
                    onPressed: onToggleAnnotations,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// Mostra a barra flutuante somente quando há documento aberto.
class _ToolbarOverlay extends StatelessWidget {
  final PdfEngine engine;

  const _ToolbarOverlay({required this.engine});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: engine,
      builder: (context, _) {
        if (!engine.hasDocument) return const SizedBox.shrink();
        return RepaintBoundary(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: const FloatingToolbar(),
            ),
          ),
        );
      },
    );
  }
}
