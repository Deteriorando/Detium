import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../domain/selection_handle_shape.dart';
import '../selection/pdf_selection_controller.dart';

/// Sobreposição com as duas alças de seleção no formato escolhido.
///
/// O pdfrx só exibe as alças internas para ponteiros de toque. Para mouse,
/// caneta ou seleção programática no desktop, esta sobreposição usa o mesmo
/// [buildPdfSelectionHandle] e permite arrastar as alças pela mesma API do
/// controlador de seleção.
class PdfSelectionHandleOverlay extends StatefulWidget {
  const PdfSelectionHandleOverlay({
    super.key,
    required this.selection,
    required this.controller,
    required this.shape,
    required this.anchorA,
    required this.anchorB,
    required this.rectA,
    required this.rectB,
    required this.viewSize,
  });

  final PdfSelectionController selection;
  final PdfViewerController controller;
  final PdfSelectionHandleShape shape;
  final PdfTextSelectionAnchor anchorA;
  final PdfTextSelectionAnchor anchorB;
  final Rect rectA;
  final Rect rectB;
  final Size viewSize;

  @override
  State<PdfSelectionHandleOverlay> createState() =>
      _PdfSelectionHandleOverlayState();
}

class _PdfSelectionHandleOverlayState extends State<PdfSelectionHandleOverlay> {
  PdfTextSelectionAnchorType? _hovered;
  PdfTextSelectionAnchorType? _dragging;

  void _startDrag(PdfTextSelectionAnchor anchor, DragStartDetails details) {
    final documentPosition = widget.controller.globalToDocument(
      details.globalPosition,
    );
    if (documentPosition == null) return;
    setState(() => _dragging = anchor.type);
    widget.selection.beginSelectionHandleDrag(anchor, documentPosition);
  }

  void _updateDrag(DragUpdateDetails details) {
    final documentPosition = widget.controller.globalToDocument(
      details.globalPosition,
    );
    if (documentPosition != null) {
      widget.selection.updateSelectionHandleDrag(documentPosition);
    }
  }

  void _endDrag(DragEndDetails details) {
    final documentPosition = widget.controller.globalToDocument(
      details.globalPosition,
    );
    if (documentPosition != null) {
      widget.selection.updateSelectionHandleDrag(documentPosition);
    }
    widget.selection.endSelectionHandleDrag();
    if (mounted) setState(() => _dragging = null);
  }

  void _cancelDrag() {
    widget.selection.endSelectionHandleDrag();
    if (mounted) setState(() => _dragging = null);
  }

  Widget _buildHandle(PdfTextSelectionAnchor anchor, Rect rect) {
    final dragging = _dragging == anchor.type;
    final state = dragging
        ? PdfViewerTextSelectionAnchorHandleState.dragging
        : _hovered == anchor.type
        ? PdfViewerTextSelectionAnchorHandleState.hover
        : PdfViewerTextSelectionAnchorHandleState.normal;
    final handle = buildPdfSelectionHandle(
      context,
      anchor,
      state,
      widget.shape,
    );
    final child = MouseRegion(
      key: ValueKey('selection-handle-${anchor.type.name}'),
      cursor: dragging ? SystemMouseCursors.none : SystemMouseCursors.move,
      onEnter: (_) {
        if (_dragging != null || _hovered == anchor.type) return;
        setState(() => _hovered = anchor.type);
      },
      onExit: (_) {
        if (_hovered != anchor.type) return;
        setState(() => _hovered = null);
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        dragStartBehavior: DragStartBehavior.down,
        onPanStart: (details) => _startDrag(anchor, details),
        onPanUpdate: _updateDrag,
        onPanEnd: _endDrag,
        onPanCancel: _cancelDrag,
        child: Listener(
          onPointerDown: (event) =>
              widget.selection.notePointerOnContextMenu(event.pointer),
          child: handle,
        ),
      ),
    );

    final width = widget.viewSize.width;
    final height = widget.viewSize.height;
    final ltr =
        anchor.direction == PdfTextDirection.ltr ||
        anchor.direction == PdfTextDirection.unknown;
    if (anchor.type == PdfTextSelectionAnchorType.a) {
      return Positioned(
        left: ltr ? null : rect.right,
        right: ltr ? width - rect.left : null,
        bottom: height - rect.top,
        child: child,
      );
    }
    return Positioned(
      left: ltr ? rect.right : null,
      right: ltr ? null : width - rect.left,
      top: rect.bottom,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        _buildHandle(widget.anchorA, widget.rectA),
        _buildHandle(widget.anchorB, widget.rectB),
      ],
    );
  }
}

/// Constrói a alça de seleção de texto no formato escolhido pelo usuário.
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
