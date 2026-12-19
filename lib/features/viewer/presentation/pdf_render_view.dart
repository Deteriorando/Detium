import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../domain/marking_overlay.dart';
import '../domain/pdf_engine.dart';
import '../domain/selection_markup.dart';
import 'selection/pdf_selection_controller.dart';
import 'selection/pdf_selection_menu.dart';
import 'pdf_viewer_key_handler.dart';
import 'widgets/pdf_viewer_states.dart';

/// Cria uma marcação livre a partir da seleção atual.
typedef CreateMarkingCallback =
    Future<void> Function(SelectionMarkup selection);

/// Renderiza o documento aberto na [PdfEngine] usando pdfrx/PDFium.
///
/// Escuta a engine, mas só reconstrói quando algo estrutural muda (documento,
/// carregamento ou ferramenta de seleção). Notificações de página/zoom não
/// recriam o [PdfViewer]. As marcações são repintadas quando o `Listenable`
/// injetado pelo app notifica.
class PdfRenderView extends StatefulWidget {
  final PdfEngine engine;
  final VoidCallback onSelectPdf;

  /// Chamado com o texto e a geometria da seleção quando o usuário escolhe
  /// "Anotar" no menu de contexto. Nulo desativa o item.
  final Future<void> Function(SelectionMarkup selection)? onAnnotateSelection;

  /// Chamado quando o usuário escolhe "Marcar" no menu de contexto ou usa o
  /// botão de marcação da barra flutuante. Nulo desativa o item.
  final CreateMarkingCallback? onFreeMarking;

  /// Notifica quando as marcações persistidas mudam para repintar o PDF.
  final Listenable? markingsListenable;

  /// Devolve as marcações do documento para o callback de pintura.
  final MarkingOverlayBuilder? markingsOverlayBuilder;

  /// Entrega o controller de seleção para a barra flutuante acionar o botão de
  /// marcação livre sobre a seleção atual.
  final ValueChanged<PdfSelectionController>? onSelectionControllerCreated;

  const PdfRenderView({
    super.key,
    required this.engine,
    required this.onSelectPdf,
    this.onAnnotateSelection,
    this.onFreeMarking,
    this.markingsListenable,
    this.markingsOverlayBuilder,
    this.onSelectionControllerCreated,
  });

  @override
  State<PdfRenderView> createState() => _PdfRenderViewState();
}

class _PdfRenderViewState extends State<PdfRenderView> {
  late String _signature;
  late PdfSelectionController _selection;
  late PdfViewerKeyHandler _keyHandler;

  PdfEngine get _engine => widget.engine;

  String _computeSignature() {
    return [
      _engine.isLoading,
      _engine.hasDocument,
      _engine.isSelection,
      _engine.documentRevision,
      _engine.pdfFile?.path ?? '-',
    ].join('|');
  }

  void _initInteraction() {
    _selection = PdfSelectionController(
      engine: _engine,
      onMessage: _showMessage,
    );
    _keyHandler = PdfViewerKeyHandler(
      engine: _engine,
      selection: _selection,
    );
    widget.onSelectionControllerCreated?.call(_selection);
  }

  @override
  void initState() {
    super.initState();
    _signature = _computeSignature();
    _initInteraction();
    _engine.addListener(_onEngineChanged);
    widget.markingsListenable?.addListener(_onMarkingsChanged);
  }

  @override
  void didUpdateWidget(covariant PdfRenderView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.markingsListenable != widget.markingsListenable) {
      oldWidget.markingsListenable?.removeListener(_onMarkingsChanged);
      widget.markingsListenable?.addListener(_onMarkingsChanged);
    }
    if (oldWidget.engine != widget.engine) {
      oldWidget.engine.removeListener(_onEngineChanged);
      _selection.dispose();
      widget.engine.addListener(_onEngineChanged);
      _signature = _computeSignature();
      _initInteraction();
    }
  }

  @override
  void dispose() {
    _selection.dispose();
    widget.markingsListenable?.removeListener(_onMarkingsChanged);
    _engine.removeListener(_onEngineChanged);
    super.dispose();
  }

  void _onMarkingsChanged() {
    if (!mounted) return;
    setState(() {});
  }

  void _onEngineChanged() {
    final nextSignature = _computeSignature();
    if (nextSignature == _signature || !mounted) return;
    _signature = nextSignature;
    setState(() {});
  }

  void _showMessage(String message) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    
    messenger..hideCurrentSnackBar()..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(milliseconds: 1500),
        ),
      );
  }

  Widget? _buildContextMenu(
    BuildContext context,
    PdfViewerContextMenuBuilderParams params,
  ) {
    return buildPdfSelectionContextMenu(
      params,
      onCopy: () => unawaited(_selection.copySelection()),
      onSelectAll: _selection.selectAll,
      onAnnotate: widget.onAnnotateSelection == null
          ? null
          : () => unawaited(_annotateSelection()),
      onMark: widget.onFreeMarking == null
          ? null
          : () => unawaited(_markSelection()),
    );
  }

  Future<void> _annotateSelection() async {
    final callback = widget.onAnnotateSelection;
    if (callback == null) return;
    final markup = await _selection.selectedMarkup();
    if (!mounted || markup == null) return;
    await callback(markup);
  }

  Future<void> _markSelection() async {
    final callback = widget.onFreeMarking;
    if (callback == null) return;
    final markup = await _selection.selectedMarkup();
    if (!mounted) return;
    if (markup == null) {
      _showMessage('Selecione um texto para marcar.');
      return;
    }
    await callback(markup);
  }

  /// Pinta as marcações persistidas sobre as páginas visíveis.
  List<PdfViewerPagePaintCallback>? _markingPaintCallbacks() {
    final builder = widget.markingsOverlayBuilder;
    final documentPath = _engine.pdfFile?.path;
    if (builder == null || documentPath == null) return null;
    return [
      (canvas, pageRect, page) {
        for (final span in builder(documentPath)) {
          if (span.page != page.pageNumber) continue;
          final paint = Paint()..color = Color(span.colorArgb);
          for (final rect in span.rects) {
            canvas.drawRect(
              rect
                  .toRect(page: page, scaledPageSize: pageRect.size)
                  .translate(pageRect.left, pageRect.top),
              paint,
            );
          }
        }
      },
    ];
  }

  /// Parâmetros comuns: orçamento de cache de páginas, seleção de texto e
  /// callbacks de ciclo de vida do documento.
  PdfViewerParams _params() {
    return PdfViewerParams(
      maxImageBytesCachedOnMemory: PdfEngine.imageCacheBudgetBytes,
      textSelectionParams: PdfTextSelectionParams(enabled: _engine.isSelection),
      keyHandlerParams: const PdfViewerKeyHandlerParams(autofocus: true),
      onKey: (_, key, isRealKeyPress) => _keyHandler.handleKey(key, isRealKeyPress),
      onGeneralTap: (_, controller, details) => _selection.handleGeneralTap(controller, details),
      buildContextMenu: _buildContextMenu,
      pagePaintCallbacks: _markingPaintCallbacks(),
      onViewerReady: (document, _) => _engine.onDocumentLoaded(document.pages.length),
      onPageChanged: _engine.onPageChanged,
    );
  }

  /// Envolve o viewer com o tema de seleção e o contador de cliques múltiplos.
  Widget _withInteraction(Widget child) {
    return Listener(
      onPointerDown: _selection.handlePointerDown,
      child: _withSelectionTheme(child),
    );
  }

  /// Destaca o texto selecionado com o azul do app.
  Widget _withSelectionTheme(Widget child) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        textSelectionTheme: theme.textSelectionTheme.copyWith(
          selectionColor: Colors.blue.withValues(alpha: 0.28),
          selectionHandleColor: Colors.blue,
        ),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_engine.isLoading) {
      return const PdfViewerLoadingState();
    }

    if (!_engine.hasDocument) {
      return PdfViewerEmptyState(
        error: _engine.loadError,
        onSelectPdf: widget.onSelectPdf,
      );
    }

    final file = _engine.pdfFile;
    if (file == null) {
      return const Center(child: Text("Erro ao renderizar o documento."));
    }
    final revision = _engine.documentRevision;

    return _withInteraction(
      PdfViewer.file(
        file.path,
        key: ValueKey('file-$revision-${file.path}'),
        controller: _engine.pdfViewerController,
        params: _params(),
        initialPageNumber: _engine.initialPage,
      ),
    );
  }
}
