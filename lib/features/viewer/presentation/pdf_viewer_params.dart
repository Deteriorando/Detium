import 'dart:ui' show Color, Paint;

import 'package:pdfrx/pdfrx.dart';

import '../domain/marking_overlay.dart';
import '../domain/pdf_engine.dart';
import 'pdf_viewer_key_handler.dart';
import 'selection/pdf_selection_controller.dart';

/// Monta o callback que pinta as marcações persistidas sobre cada página.
///
/// O `viewer` só conhece [MarkingOverlayBuilder]; a conversão das marcações
/// persistidas para [MarkingOverlaySpan] acontece no app.
List<PdfViewerPagePaintCallback>? buildMarkingPaintCallbacks({
  required MarkingOverlayBuilder? builder,
  required String? documentPath,
}) {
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

/// Parâmetros do `PdfViewer`: orçamento de cache, seleção de texto, atalhos,
/// menu de contexto, pintura das marcações e ciclo de vida do documento.
PdfViewerParams buildPdfViewerParams({
  required PdfEngine engine,
  required PdfSelectionController selection,
  required PdfViewerKeyHandler keyHandler,
  required PdfViewerContextMenuBuilder buildContextMenu,
  List<PdfViewerPagePaintCallback>? pagePaintCallbacks,
}) {
  return PdfViewerParams(
    maxImageBytesCachedOnMemory: PdfEngine.imageCacheBudgetBytes,
    textSelectionParams: PdfTextSelectionParams(enabled: engine.isSelection),
    keyHandlerParams: const PdfViewerKeyHandlerParams(autofocus: true),
    onKey: (_, key, isRealKeyPress) =>
        keyHandler.handleKey(key, isRealKeyPress),
    onGeneralTap: (_, controller, details) =>
        selection.handleGeneralTap(controller, details),
    buildContextMenu: buildContextMenu,
    pagePaintCallbacks: pagePaintCallbacks,
    onViewerReady: (document, _) =>
        engine.onDocumentLoaded(document.pages.length),
    onPageChanged: engine.onPageChanged,
  );
}
