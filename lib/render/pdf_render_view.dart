// ignore_for_file: file_names

import 'package:material_ui/material_ui.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'pdf_engine.dart';

class PdfRenderView extends StatelessWidget {
  final PdfEngine engine;

  const PdfRenderView({super.key, required this.engine});

  @override
  Widget build(BuildContext context) {
    if (engine.isLoading) {
      return const Center(child: LinearProgressIndicator());
    }

    if (!engine.hasDocument) {
      return Center(
        child: ElevatedButton.icon(
          onPressed: engine.selectAndLoad,
          icon: const Icon(Icons.picture_as_pdf),
          label: const Text("Selecionar arquivo PDF"),
        ),
      );
    }

    final bytes = engine.pdfBytes;
    final file = engine.pdfFile;

    if (bytes != null) {
      return SfPdfViewer.memory(
        bytes,
        key: ValueKey(bytes.lengthInBytes),
        controller: engine.pdfViewerController,
        enableTextSelection: engine.isSelection,
        onDocumentLoaded: (details) =>
            engine.onDocumentLoaded(details.document.pages.count),
        onPageChanged: (details) => engine.onPageChanged(details.newPageNumber),
        onZoomLevelChanged: (details) =>
            engine.onZoomLevelChanged(details.newZoomLevel),
      );
    }

    if (file != null) {
      return SfPdfViewer.file(
        file,
        key: ValueKey(file.path),
        controller: engine.pdfViewerController,
        enableTextSelection: engine.isSelection,
        onDocumentLoaded: (details) =>
            engine.onDocumentLoaded(details.document.pages.count),
        onPageChanged: (details) => engine.onPageChanged(details.newPageNumber),
        onZoomLevelChanged: (details) =>
            engine.onZoomLevelChanged(details.newZoomLevel),
      );
    }

    return const Center(child: Text("Erro ao renderizar o documento."));
  }
}
