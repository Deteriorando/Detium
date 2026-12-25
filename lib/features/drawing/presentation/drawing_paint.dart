import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../domain/drawing_controller.dart';
import '../domain/drawing_stroke.dart';

/// Pinta um traço sobre os [points] já convertidos para a tela ou documento.
void paintStroke(Canvas canvas, List<Offset> points, int argb, double width) {
  if (points.isEmpty) return;
  final paint = Paint()
    ..color = Color(argb)
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;
  if (points.length == 1) {
    canvas.drawCircle(
      points.first,
      width / 2,
      paint..style = PaintingStyle.fill,
    );
    return;
  }
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  for (final point in points.skip(1)) {
    path.lineTo(point.dx, point.dy);
  }
  canvas.drawPath(path, paint);
}

/// Callback de página. Deve vir depois do das marcações, para o desenho ficar
/// por cima do marca-texto.
PdfViewerPagePaintCallback buildDrawingPaintCallback(
  DrawingController controller,
  String documentPath,
) {
  return (canvas, pageRect, page) {
    for (final DrawingStroke stroke in controller.forDocument(documentPath)) {
      if (stroke.page != page.pageNumber) continue;
      paintStroke(
        canvas,
        [
          for (final point in stroke.points)
            PdfPoint(point.x, point.y).toOffset(
                  page: page,
                  scaledPageSize: pageRect.size,
                ) +
                pageRect.topLeft,
        ],
        stroke.argb,
        stroke.width * pageRect.width / page.width,
      );
    }
  };
}
