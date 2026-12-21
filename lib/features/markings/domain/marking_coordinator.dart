import 'package:pdfrx/pdfrx.dart';

import 'marking.dart';
import 'marking_overlay.dart';
import 'markings_controller.dart';
import '../../viewer/domain/selection/selection_markup.dart';

/// Coordena a integração das marcações com o visualizador de PDF.
class MarkingCoordinator {
  MarkingCoordinator({required this.controller, required this.highlightColor});

  final MarkingsController controller;
  final MarkingColor Function() highlightColor;

  /// Converte a geometria da seleção para o modelo persistido.
  List<MarkingSpan> toMarkingSpans(SelectionMarkup selection) {
    return [
      for (final span in selection.spans)
        if (span.rects.isNotEmpty)
          MarkingSpan(
            page: span.page,
            rects: [
              for (final rect in span.rects)
                MarkingRect(
                  left: rect.left,
                  top: rect.top,
                  right: rect.right,
                  bottom: rect.bottom,
                ),
            ],
          ),
    ];
  }

  /// Constrói as marcações do documento em coordenadas de pintura.
  List<MarkingOverlaySpan> buildOverlay(String documentPath) {
    final result = <MarkingOverlaySpan>[];

    for (final marking in controller.forDocument(documentPath)) {
      for (final span in marking.spans) {
        if (span.rects.isEmpty) continue;

        result.add(
          MarkingOverlaySpan(
            page: span.page,
            colorArgb: marking.color.argb,
            rects: [
              for (final rect in span.rects)
                PdfRect(rect.left, rect.top, rect.right, rect.bottom),
            ],
          ),
        );
      }
    }

    return result;
  }
}
