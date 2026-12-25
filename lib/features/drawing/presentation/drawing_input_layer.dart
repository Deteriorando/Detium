import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../domain/drawing_controller.dart';
import '../domain/drawing_stroke.dart';
import 'drawing_paint.dart';

/// Camada sobre o PDF que transforma o arraste em traços ou em apagamento.
///
/// É translúcida: a roda do mouse e a pinça continuam chegando ao leitor.
class DrawingInputLayer extends StatefulWidget {
  const DrawingInputLayer({
    super.key,
    required this.controller,
    required this.viewer,
    required this.documentPath,
  });

  final DrawingController controller;
  final PdfViewerController viewer;
  final String documentPath;

  @override
  State<DrawingInputLayer> createState() => _DrawingInputLayerState();
}

class _DrawingInputLayerState extends State<DrawingInputLayer> {
  final Set<int> _pointers = {};
  int? _active;
  int _page = 0;
  final List<DrawingPoint> _points = [];
  final List<Offset> _screen = [];
  double _screenWidth = 0;

  /// Onde desenhar o círculo da borracha.
  Offset? _cursor;
  Offset? _lastErase;

  /// Página sob [local] e o ponto nas coordenadas dela. [onPage] mantém o
  /// traço na página em que começou.
  ({int page, DrawingPoint point, double scale, Offset local})? _locate(
    Offset local, {
    int? onPage,
  }) {
    final viewer = widget.viewer;
    if (!viewer.isReady) return null;
    final matrix = viewer.value;
    final inDocument = MatrixUtils.transformPoint(
      Matrix4.inverted(matrix),
      local,
    );
    final layouts = viewer.layout.pageLayouts;
    final index = onPage != null
        ? onPage - 1
        : layouts.indexWhere((rect) => rect.contains(inDocument));
    if (index < 0 || index >= layouts.length) return null;
    final rect = layouts[index];
    final page = viewer.document.pages[index];
    final clamped = Offset(
      inDocument.dx.clamp(rect.left, rect.right),
      inDocument.dy.clamp(rect.top, rect.bottom),
    );
    final point = (clamped - rect.topLeft).toPdfPoint(
      page: page,
      scaledPageSize: rect.size,
    );
    return (
      page: index + 1,
      point: DrawingPoint(point.x, point.y),
      // Pixels de tela por unidade do PDF.
      scale: rect.width / page.width * viewer.currentZoom,
      local: MatrixUtils.transformPoint(matrix, clamped),
    );
  }

  void _down(PointerDownEvent event) {
    _pointers.add(event.pointer);
    // Segundo dedo: é uma pinça, não um desenho.
    if (_pointers.length > 1) return _cancel();
    if (event.kind == PointerDeviceKind.mouse &&
        event.buttons != kPrimaryButton) {
      return;
    }
    _moveCursor(event.localPosition);
    final hit = _locate(event.localPosition);
    if (hit == null) return;
    _active = event.pointer;
    _page = hit.page;
    _screenWidth = widget.controller.width * hit.scale;
    _lastErase = event.localPosition;
    _extend(hit);
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer != _active) return;
    _moveCursor(event.localPosition);
    if (widget.controller.tool == DrawingTool.eraser) {
      return _eraseTo(event.localPosition);
    }
    final hit = _locate(event.localPosition, onPage: _page);
    if (hit != null) _extend(hit);
  }

  void _moveCursor(Offset local) {
    if (widget.controller.tool != DrawingTool.eraser) return;
    setState(() => _cursor = local);
  }

  /// Apaga também o caminho entre dois eventos, para o arraste rápido não
  /// deixar falhas.
  void _eraseTo(Offset local) {
    final from = _lastErase ?? local;
    _lastErase = local;
    final steps = math.max(
      1,
      ((local - from).distance / (widget.controller.eraserRadius / 2)).ceil(),
    );
    for (var i = 1; i <= steps; i++) {
      final hit = _locate(Offset.lerp(from, local, i / steps)!, onPage: _page);
      if (hit != null) _extend(hit);
    }
  }

  void _extend(
    ({int page, DrawingPoint point, double scale, Offset local}) hit,
  ) {
    if (widget.controller.tool == DrawingTool.eraser) {
      widget.controller.eraseAt(
        widget.documentPath,
        hit.page,
        hit.point,
        widget.controller.eraserRadius / hit.scale,
      );
      return;
    }
    setState(() {
      _points.add(hit.point);
      _screen.add(hit.local);
    });
  }

  void _up(PointerEvent event) {
    _pointers.remove(event.pointer);
    // No toque não há cursor depois de soltar.
    if (event.kind != PointerDeviceKind.mouse) {
      setState(() => _cursor = null);
    }
    if (event.pointer != _active) return;
    if (widget.controller.tool == DrawingTool.eraser) {
      unawaited(widget.controller.endErase());
    } else if (_points.isNotEmpty) {
      unawaited(
        widget.controller.add(
          DrawingStroke(
            documentPath: widget.documentPath,
            page: _page,
            argb: widget.controller.color,
            width: widget.controller.width,
            points: List.of(_points),
          ),
        ),
      );
    }
    _cancel();
  }

  void _cancel() {
    unawaited(widget.controller.endErase());
    setState(() {
      _active = null;
      _points.clear();
      _screen.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final eraser = widget.controller.tool == DrawingTool.eraser;
    return MouseRegion(
      opaque: false,
      onExit: (_) => setState(() => _cursor = null),
      child: Listener(
        key: const ValueKey('drawing-input-layer'),
        behavior: HitTestBehavior.translucent,
        onPointerDown: _down,
        onPointerMove: _move,
        onPointerUp: _up,
        onPointerCancel: _up,
        onPointerHover: (event) => _moveCursor(event.localPosition),
        child: CustomPaint(
          size: Size.infinite,
          painter: _CurrentStrokePainter(
            List.of(_screen),
            widget.controller.color,
            _screenWidth,
            eraser ? _cursor : null,
            widget.controller.eraserRadius,
          ),
        ),
      ),
    );
  }
}

class _CurrentStrokePainter extends CustomPainter {
  const _CurrentStrokePainter(
    this.points,
    this.argb,
    this.width,
    this.eraser,
    this.eraserRadius,
  );

  final List<Offset> points;
  final int argb;
  final double width;
  final Offset? eraser;
  final double eraserRadius;

  @override
  void paint(Canvas canvas, Size size) {
    paintStroke(canvas, points, argb, width);
    final center = eraser;
    if (center == null) return;
    // Dois contornos, para aparecer em página clara ou escura.
    final ring = Paint()..style = PaintingStyle.stroke;
    canvas.drawCircle(
      center,
      eraserRadius,
      ring
        ..color = Colors.white
        ..strokeWidth = 3,
    );
    canvas.drawCircle(
      center,
      eraserRadius,
      ring
        ..color = Colors.black87
        ..strokeWidth = 1,
    );
  }

  /// Não intercepta o toque, que precisa chegar também ao PDF.
  @override
  bool hitTest(Offset position) => false;

  @override
  bool shouldRepaint(_CurrentStrokePainter old) => true;
}
