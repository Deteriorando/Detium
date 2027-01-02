import 'dart:async';
import 'dart:ui' show Offset;

import 'package:flutter/widgets.dart' show BuildContext, Rect;
import 'package:pdfrx/pdfrx.dart';

import '../../domain/selection/text_selection_range.dart';

/// Conversões e buscas geométricas usadas pela seleção de texto.
///
/// Mantém fora do controlador de interação a matemática de âncoras, alças e
/// mapeamento entre coordenadas do documento, da tela e do texto da página.
class SelectionGeometry {
  const SelectionGeometry._();

  /// Calcula as âncoras locais do menu a partir dos pontos da seleção atual.
  ///
  /// No comportamento padrão devolve a âncora principal logo abaixo do início
  /// do trecho. Na seleção avançada devolve os dois cantos da seleção para o
  /// painel se posicionar acima, abaixo ou no centro da área visível.
  static ({Offset anchorA, Offset? anchorB}) contextMenuAnchors(
    BuildContext context,
    PdfViewerController controller, {
    required bool hasActiveSelection,
    Offset? contextMenuDocumentPosition,
    bool advanced = false,
  }) {
    const fallback = (anchorA: Offset(16, 16), anchorB: null);
    if (!controller.isReady) return fallback;
    final delegate = controller.textSelectionDelegate;
    if (!hasActiveSelection) {
      if (contextMenuDocumentPosition != null) {
        try {
          final local = delegate.doc2local.offsetToLocal(
            context,
            contextMenuDocumentPosition,
          );
          if (local != null) return (anchorA: local, anchorB: null);
        } catch (_) {}
      }
      return fallback;
    }
    PdfTextSelectionRange? range;
    try {
      range = delegate.textSelectionPointRange;
    } catch (_) {
      range = null;
    }
    if (range == null) return fallback;

    Rect? startRect;
    Rect? endRect;
    try {
      startRect = _localSelectionPointRect(
        context,
        controller,
        delegate,
        range.start,
      );
      endRect = _localSelectionPointRect(
        context,
        controller,
        delegate,
        range.end,
      );
    } catch (_) {
      startRect = null;
      endRect = null;
    }
    if (startRect == null && endRect == null) return fallback;
    final start = startRect ?? endRect!;
    final end = endRect ?? start;

    if (advanced) {
      return (
        anchorA: Offset(start.left, start.top),
        anchorB: Offset(end.right, end.bottom),
      );
    }
    return (anchorA: Offset(start.left, start.bottom + 6), anchorB: null);
  }

  /// Devolve as âncoras completas (geometria e página) da seleção atual.
  static ({PdfTextSelectionAnchor anchorA, PdfTextSelectionAnchor anchorB})?
  selectionAnchors(
    PdfViewerController controller, {
    required bool Function() isCancelled,
  }) {
    if (isCancelled() || !controller.isReady) return null;
    final delegate = controller.textSelectionDelegate;
    if (!delegate.hasSelectedText) return null;
    PdfTextSelectionRange? range;
    try {
      range = delegate.textSelectionPointRange;
    } catch (_) {
      range = null;
    }
    if (range == null) return null;
    final anchorA = anchorForPoint(
      controller,
      range.start,
      PdfTextSelectionAnchorType.a,
    );
    final anchorB = anchorForPoint(
      controller,
      range.end,
      PdfTextSelectionAnchorType.b,
    );
    if (anchorA == null || anchorB == null) return null;
    return (anchorA: anchorA, anchorB: anchorB);
  }

  static PdfTextSelectionAnchor? anchorForPoint(
    PdfViewerController controller,
    PdfTextSelectionPoint point,
    PdfTextSelectionAnchorType type,
  ) {
    final pageNumber = point.text.pageNumber;
    if (pageNumber < 1 ||
        pageNumber > controller.pages.length ||
        pageNumber > controller.layout.pageLayouts.length) {
      return null;
    }
    final charRects = point.text.charRects;
    if (charRects.isEmpty) return null;
    final index = point.index.clamp(0, charRects.length - 1);
    final page = controller.pages[pageNumber - 1];
    final pageRect = controller.layout.pageLayouts[pageNumber - 1];
    final rect = charRects[index].toRectInDocument(
      page: page,
      pageRect: pageRect,
    );
    final direction =
        point.text.getFragmentForTextIndex(index)?.direction ??
        PdfTextDirection.ltr;
    return PdfTextSelectionAnchor(rect, direction, type, point.text, index);
  }

  /// Converte uma posição do documento no ponto de texto mais próximo.
  static FutureOr<PdfTextSelectionPoint?> pointForDocumentPosition(
    PdfViewerController controller,
    Offset documentPosition, {
    required bool Function() isCancelled,
  }) {
    return controller.useDocument<PdfTextSelectionPoint?>((document) async {
      if (isCancelled() || !controller.isReady) return null;
      final pages = controller.pages;
      final layouts = controller.layout.pageLayouts;
      final count = pages.length < layouts.length
          ? pages.length
          : layouts.length;
      if (count == 0) return null;
      var pageIndex = -1;
      for (var i = 0; i < count; i++) {
        if (layouts[i].contains(documentPosition)) {
          pageIndex = i;
          break;
        }
      }
      if (pageIndex < 0) {
        var bestDistance = double.infinity;
        for (var i = 0; i < count; i++) {
          final distance = _distanceSquaredToRect(layouts[i], documentPosition);
          if (distance < bestDistance) {
            bestDistance = distance;
            pageIndex = i;
          }
        }
      }
      if (pageIndex < 0) return null;
      final page = pages[pageIndex];
      if (!page.isLoaded) return null;
      final text = await PdfPageTextCache.forDocument(document).load(page);
      if (isCancelled() ||
          !controller.isReady ||
          !identical(controller.document, document) ||
          text.charRects.isEmpty) {
        return null;
      }
      final pageRect = layouts[pageIndex];
      final pagePoint = (documentPosition - pageRect.topLeft).toPdfPoint(
        page: page,
        scaledPageSize: pageRect.size,
      );
      var bestIndex = 0;
      var bestDistance = double.infinity;
      var top = -double.infinity;
      var bottom = double.infinity;
      for (var i = 0; i < text.charRects.length; i++) {
        final rect = text.charRects[i];
        top = top > rect.top ? top : rect.top;
        bottom = bottom < rect.bottom ? bottom : rect.bottom;
        final distance = rect.distanceSquaredTo(pagePoint);
        if (distance < bestDistance) {
          bestDistance = distance;
          bestIndex = i;
        }
      }
      // Nas margens da página, segue a ordem do texto até o limite da página,
      // como o arraste nativo das alças do pdfrx.
      if (pagePoint.y > top) bestIndex = 0;
      if (pagePoint.y < bottom) bestIndex = text.charRects.length - 1;
      return PdfTextSelectionPoint(text, bestIndex);
    });
  }

  /// Seleciona a linha ou o parágrafo sob uma posição do documento.
  static Future<void> selectTextUnitAtPosition(
    PdfViewerController controller,
    Offset documentPosition, {
    required bool paragraph,
    required bool Function() isCancelled,
  }) async {
    await controller.useDocument<void>((document) async {
      final pageIndex = controller.layout.pageLayouts.indexWhere(
        (rect) => rect.contains(documentPosition),
      );
      if (pageIndex < 0 || pageIndex >= document.pages.length) return;
      final page = document.pages[pageIndex];
      if (!page.isLoaded) return;
      final text = await PdfPageTextCache.forDocument(document).load(page);
      if (isCancelled() ||
          !controller.isReady ||
          !identical(controller.document, document)) {
        return;
      }
      final pageRect = controller.layout.pageLayouts[pageIndex];
      final point = documentPosition
          .translate(-pageRect.left, -pageRect.top)
          .toPdfPoint(page: page, scaledPageSize: pageRect.size);
      final index = findClosestTextIndex(text, point);
      if (index == null) return;
      final range = paragraph
          ? selectParagraphAt(text, index)
          : selectLineAt(text, index);
      if (range == null) return;
      await controller.textSelectionDelegate.setTextSelectionPointRange(
        PdfTextSelectionRange.fromPoints(
          PdfTextSelectionPoint(text, range.start),
          PdfTextSelectionPoint(text, range.end - 1),
        ),
      );
    });
  }

  static double _distanceSquaredToRect(Rect rect, Offset point) {
    final dx = point.dx < rect.left
        ? rect.left - point.dx
        : point.dx > rect.right
        ? point.dx - rect.right
        : 0.0;
    final dy = point.dy < rect.top
        ? rect.top - point.dy
        : point.dy > rect.bottom
        ? point.dy - rect.bottom
        : 0.0;
    return dx * dx + dy * dy;
  }

  static Rect? _localSelectionPointRect(
    BuildContext context,
    PdfViewerController controller,
    PdfTextSelectionDelegate delegate,
    PdfTextSelectionPoint point,
  ) {
    final pageNumber = point.text.pageNumber;
    if (pageNumber < 1 ||
        pageNumber > controller.pages.length ||
        pageNumber > controller.layout.pageLayouts.length) {
      return null;
    }
    final charRects = point.text.charRects;
    if (charRects.isEmpty) return null;
    final index = point.index.clamp(0, charRects.length - 1);
    final rect = charRects[index].toRectInDocument(
      page: controller.pages[pageNumber - 1],
      pageRect: controller.layout.pageLayouts[pageNumber - 1],
    );
    return delegate.doc2local.rectToLocal(context, rect);
  }
}
