import 'dart:ui' show Color, Paint;

import 'package:pdfrx/pdfrx.dart';

import '../../../markings/domain/marking_overlay.dart';
import '../../domain/pdf_engine.dart';
import '../../domain/pdf_tool.dart';
import '../../domain/selection_handle_shape.dart';
import '../input/pdf_viewer_key_handler.dart';
import '../selection/pdf_selection_controller.dart';
import 'pdf_selection_handles.dart';

/// Quantidade padrão de rolagem por evento da roda do mouse (40% do slider).
const double defaultMouseScrollAmount = 0.4;

/// Escala aplicada ao valor escolhido nas configurações. Com 5x, o padrão de
/// 40% já fica 6 vezes mais rápido que o padrão do pdfrx e os valores a partir
/// daí aceleram proporcionalmente.
const double mouseScrollSpeedScale = 5.0;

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
///
/// O menu de contexto do próprio pdfrx fica desativado (`buildContextMenu`
/// devolve `null`): a caixa é montada pela sobreposição do app
/// ([viewerOverlayBuilder]) para seguir a regra
/// `hasActiveSelection && !isSelecting` e aparecer após arraste/duplo clique.
PdfViewerParams buildPdfViewerParams({
  required PdfEngine engine,
  required PdfSelectionController selection,
  required PdfViewerKeyHandler keyHandler,
  PdfViewerOverlaysBuilder? viewerOverlayBuilder,
  List<PdfViewerPagePaintCallback>? pagePaintCallbacks,
  double? mouseScrollAmount,
  PdfSelectionHandleShape? selectionHandleShape,
}) {
  return PdfViewerParams(
    // No modo desenho o arraste desenha; roda e pinça continuam valendo.
    panEnabled: engine.tool != PdfTool.draw,
    maxImageBytesCachedOnMemory: PdfEngine.imageCacheBudgetBytes,
    scrollByMouseWheel:
        (mouseScrollAmount ?? defaultMouseScrollAmount) * mouseScrollSpeedScale,
    // Anima a rolagem/zoom do mouse e trackpad com decaimento exponencial em
    // vez de saltar a posição a cada evento da roda.
    interactionDelegateProvider:
        const PdfViewerScrollInteractionDelegateProviderPhysics(),
    textSelectionParams: PdfTextSelectionParams(
      enabled: engine.isSelection,
      // Nulo no desktop: mantém o desenho padrão do pdfrx sem alterar o
      // comportamento visual das versões desktop.
      buildSelectionHandle: selectionHandleShape == null
          ? null
          : (context, anchor, state) => buildPdfSelectionHandle(
              context,
              anchor,
              state,
              selectionHandleShape,
            ),
      onTextSelectionChange: selection.handleTextSelectionChange,
      onSelectionHandlePanStart: selection.handleSelectionHandlePanStart,
      onSelectionHandlePanEnd: selection.handleSelectionHandlePanEnd,
    ),
    keyHandlerParams: const PdfViewerKeyHandlerParams(autofocus: true),
    onKey: (_, key, isRealKeyPress) =>
        keyHandler.handleKey(key, isRealKeyPress),
    onGeneralTap: (_, controller, details) =>
        selection.handleGeneralTap(controller, details),
    buildContextMenu: (_, _) => null,
    viewerOverlayBuilder: viewerOverlayBuilder,
    pagePaintCallbacks: pagePaintCallbacks,
    onViewerReady: (document, _) =>
        engine.onDocumentLoaded(document.pages.length),
    onPageChanged: engine.onPageChanged,
  );
}
