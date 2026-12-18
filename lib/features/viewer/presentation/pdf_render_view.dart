import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../domain/pdf_engine.dart';
import 'keyboard_zoom.dart';

/// Renderiza o documento aberto na [PdfEngine] usando pdfrx/PDFium.
///
/// Escuta a engine, mas só reconstrói quando algo estrutural muda (documento,
/// carregamento ou ferramenta de seleção). Notificações de página/zoom não
/// recriam o [PdfViewer].
class PdfRenderView extends StatefulWidget {
  final PdfEngine engine;
  final VoidCallback onSelectPdf;

  const PdfRenderView({
    super.key,
    required this.engine,
    required this.onSelectPdf,
  });

  @override
  State<PdfRenderView> createState() => _PdfRenderViewState();
}

class _PdfRenderViewState extends State<PdfRenderView> {
  late String _signature;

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

  @override
  void initState() {
    super.initState();
    _signature = _computeSignature();
    _engine.addListener(_onEngineChanged);
  }

  @override
  void didUpdateWidget(covariant PdfRenderView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.engine != widget.engine) {
      oldWidget.engine.removeListener(_onEngineChanged);
      widget.engine.addListener(_onEngineChanged);
      _signature = _computeSignature();
    }
  }

  @override
  void dispose() {
    _engine.removeListener(_onEngineChanged);
    super.dispose();
  }

  void _onEngineChanged() {
    final nextSignature = _computeSignature();
    if (nextSignature == _signature || !mounted) return;
    _signature = nextSignature;
    setState(() {});
  }

  bool? _handleKey(
    PdfViewerKeyHandlerParams params,
    LogicalKeyboardKey key,
    bool isRealKeyPress,
  ) {
    return handleZoomShortcut(_engine, key) ? true : null;
  }

  /// Parâmetros comuns: orçamento de cache de páginas, seleção de texto e
  /// callbacks de ciclo de vida do documento.
  PdfViewerParams _params() {
    return PdfViewerParams(
      maxImageBytesCachedOnMemory: PdfEngine.imageCacheBudgetBytes,
      textSelectionParams: PdfTextSelectionParams(enabled: _engine.isSelection),
      keyHandlerParams: const PdfViewerKeyHandlerParams(autofocus: true),
      onKey: _handleKey,
      onViewerReady: (document, _) => _engine.onDocumentLoaded(document.pages.length),
      onPageChanged: _engine.onPageChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_engine.isLoading) {
      return const Center(child: LinearProgressIndicator());
    }

    if (!_engine.hasDocument) {
      final error = _engine.loadError;
      if (error != null) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(error, textAlign: TextAlign.center),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: widget.onSelectPdf,
                icon: const Icon(Icons.folder_open),
                label: const Text("Abrir outro PDF"),
              ),
            ],
          ),
        );
      }
      return Center(
        child: ElevatedButton.icon(
          onPressed: widget.onSelectPdf,
          icon: const Icon(Icons.picture_as_pdf),
          label: const Text("Selecionar arquivo PDF"),
        ),
      );
    }

    final url = _engine.pdfUrl;
    final bytes = _engine.pdfBytes;
    final file = _engine.pdfFile;
    final revision = _engine.documentRevision;

    if (url != null) {
      return PdfViewer.uri(
        Uri.parse(url),
        key: ValueKey('url-$revision-$url'),
        controller: _engine.pdfViewerController,
        params: _params(),
        initialPageNumber: _engine.initialPage,
      );
    }

    if (bytes != null) {
      return PdfViewer.data(
        bytes,
        sourceName: 'mem-$revision-${bytes.lengthInBytes}',
        key: ValueKey('mem-$revision-${bytes.lengthInBytes}'),
        controller: _engine.pdfViewerController,
        params: _params(),
        initialPageNumber: _engine.initialPage,
      );
    }

    if (file != null) {
      return PdfViewer.file(
        file.path,
        key: ValueKey('file-$revision-${file.path}'),
        controller: _engine.pdfViewerController,
        params: _params(),
        initialPageNumber: _engine.initialPage,
      );
    }

    return const Center(child: Text("Erro ao renderizar o documento."));
  }
}