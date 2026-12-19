import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../domain/pdf_engine.dart';
import 'selection/pdf_selection_controller.dart';
import 'selection/pdf_selection_menu.dart';
import 'pdf_viewer_key_handler.dart';
import 'widgets/pdf_viewer_states.dart';

/// Renderiza o documento aberto na [PdfEngine] usando pdfrx/PDFium.
///
/// Escuta a engine, mas só reconstrói quando algo estrutural muda (documento,
/// carregamento ou ferramenta de seleção). Notificações de página/zoom não
/// recriam o [PdfViewer].
class PdfRenderView extends StatefulWidget {
  final PdfEngine engine;
  final VoidCallback onSelectPdf;

  /// Chamado com o texto selecionado quando o usuário escolhe "Anotar" no
  /// menu de contexto. Nulo desativa o item (ex.: testes sem anotações).
  final Future<void> Function(String text)? onAnnotateSelection;

  const PdfRenderView({
    super.key,
    required this.engine,
    required this.onSelectPdf,
    this.onAnnotateSelection,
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
      _engine.pdfUrl ?? '-',
      _engine.pdfFile?.path ?? '-',
      _engine.pdfBytes?.length ?? '-',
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
  }

  @override
  void initState() {
    super.initState();
    _signature = _computeSignature();
    _initInteraction();
    _engine.addListener(_onEngineChanged);
  }

  @override
  void didUpdateWidget(covariant PdfRenderView oldWidget) {
    super.didUpdateWidget(oldWidget);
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
    _engine.removeListener(_onEngineChanged);
    super.dispose();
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
    );
  }

  Future<void> _annotateSelection() async {
    final callback = widget.onAnnotateSelection;
    if (callback == null) return;
    final text = await _selection.selectedText();
    if (!mounted || text == null) return;
    await callback(text);
  }

  /// Parâmetros comuns: orçamento de cache de páginas, seleção de texto e
  /// callbacks de ciclo de vida do documento.
  PdfViewerParams _params() {
    return PdfViewerParams(
      maxImageBytesCachedOnMemory: PdfEngine.imageCacheBudgetBytes,
      textSelectionParams: PdfTextSelectionParams(enabled: _engine.isSelection),
      keyHandlerParams: const PdfViewerKeyHandlerParams(autofocus: true),
      onKey: (_, key, isRealKeyPress) =>
          _keyHandler.handleKey(key, isRealKeyPress),
      onGeneralTap: (_, controller, details) =>
          _selection.handleGeneralTap(controller, details),
      buildContextMenu: _buildContextMenu,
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

    final url = _engine.pdfUrl;
    final bytes = _engine.pdfBytes;
    final file = _engine.pdfFile;
    final revision = _engine.documentRevision;

    if (url != null) {
      return _withInteraction(
        PdfViewer.uri(
          Uri.parse(url),
          key: ValueKey('url-$revision-$url'),
          controller: _engine.pdfViewerController,
          params: _params(),
          initialPageNumber: _engine.initialPage,
        ),
      );
    }

    if (bytes != null) {
      return _withInteraction(
        PdfViewer.data(
          bytes,
          sourceName: 'mem-$revision-${bytes.lengthInBytes}',
          key: ValueKey('mem-$revision-${bytes.lengthInBytes}'),
          controller: _engine.pdfViewerController,
          params: _params(),
          initialPageNumber: _engine.initialPage,
        ),
      );
    }

    if (file != null) {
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

    return const Center(child: Text("Erro ao renderizar o documento."));
  }
}
