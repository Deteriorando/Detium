import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../domain/selection_handle_shape.dart';

/// Constrói a alça de seleção de texto do visualizador mobile no formato
/// escolhido pelo usuário.
Widget buildPdfSelectionHandle(
  BuildContext context,
  PdfTextSelectionAnchor anchor,
  PdfViewerTextSelectionAnchorHandleState state,
  PdfSelectionHandleShape shape,
) {
  final theme = Theme.of(context);
  final baseColor =
      theme.textSelectionTheme.selectionHandleColor ??
      theme.colorScheme.primary;
  final (color, shadow) = switch (state) {
    PdfViewerTextSelectionAnchorHandleState.normal => (
      baseColor.withValues(alpha: 0.75),
      true,
    ),
    PdfViewerTextSelectionAnchorHandleState.dragging => (baseColor, false),
    PdfViewerTextSelectionAnchorHandleState.hover => (baseColor, true),
  };
  return CustomPaint(
    size: const Size(30, 30),
    painter: _PdfSelectionHandlePainter(
      path: _handlePath(anchor, shape),
      color: color,
      shadow: shadow,
    ),
  );
}

Path _handlePath(PdfTextSelectionAnchor anchor, PdfSelectionHandleShape shape) {
  switch (shape) {
    case PdfSelectionHandleShape.circular:
      return Path()
        ..addOval(Rect.fromCircle(center: const Offset(15, 15), radius: 12));
    case PdfSelectionHandleShape.square:
      return Path()..addRect(const Rect.fromLTWH(3, 3, 24, 24));
    case PdfSelectionHandleShape.triangular:
      final path = Path();
      switch (anchor.direction) {
        case PdfTextDirection.ltr:
          if (anchor.type == PdfTextSelectionAnchorType.a) {
            path
              ..moveTo(30, 0)
              ..lineTo(30, 30)
              ..lineTo(0, 30);
          } else {
            path
              ..moveTo(0, 0)
              ..lineTo(30, 0)
              ..lineTo(0, 30);
          }
        case PdfTextDirection.rtl:
        case PdfTextDirection.vrtl:
          if (anchor.type == PdfTextSelectionAnchorType.a) {
            path
              ..moveTo(0, 30)
              ..lineTo(30, 30)
              ..lineTo(0, 0);
          } else {
            path
              ..moveTo(0, 0)
              ..lineTo(30, 0)
              ..lineTo(30, 30);
          }
        case PdfTextDirection.unknown:
          path
            ..moveTo(0, 0)
            ..lineTo(30, 0)
            ..lineTo(30, 30)
            ..lineTo(0, 30);
      }
      path.close();
      return path;
  }
}

class _PdfSelectionHandlePainter extends CustomPainter {
  const _PdfSelectionHandlePainter({
    required this.path,
    required this.color,
    required this.shadow,
  });

  final Path path;
  final Color color;
  final bool shadow;

  @override
  void paint(Canvas canvas, Size size) {
    if (shadow) {
      canvas.drawShadow(path, const Color(0xFF000000), 4, true);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool hitTest(Offset position) {
    return position.dx >= 0 &&
        position.dx <= 30 &&
        position.dy >= 0 &&
        position.dy <= 30;
  }

  @override
  bool shouldRepaint(covariant _PdfSelectionHandlePainter oldDelegate) {
    return oldDelegate.path != path ||
        oldDelegate.color != color ||
        oldDelegate.shadow != shadow;
  }
}
