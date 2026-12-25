import 'dart:math' as math;

/// Ponto em coordenadas da página do PDF (origem no canto inferior esquerdo).
class DrawingPoint {
  const DrawingPoint(this.x, this.y);

  final double x;
  final double y;
}

/// Um traço preso a uma página.
///
/// Pontos e [width] estão em unidades do PDF, por isso o desenho mantém o
/// tamanho em relação à página em qualquer zoom.
class DrawingStroke {
  const DrawingStroke({
    required this.documentPath,
    required this.page,
    required this.argb,
    required this.width,
    required this.points,
  });

  final String documentPath;
  final int page;
  final int argb;
  final double width;
  final List<DrawingPoint> points;

  /// O que sobra depois de apagar o círculo em [center]. Devolve o próprio
  /// traço, sozinho, quando ele não é tocado.
  List<DrawingStroke> erase(DrawingPoint center, double radius) {
    // Inclui metade da espessura para não sobrar tinta dentro do círculo.
    final reach = radius + width / 2;
    bool inside(DrawingPoint p) {
      final dx = p.x - center.x;
      final dy = p.y - center.y;
      return dx * dx + dy * dy < reach * reach;
    }

    if (points.length == 1) return inside(points.single) ? const [] : [this];

    final pieces = <List<DrawingPoint>>[];
    var piece = <DrawingPoint>[if (!inside(points.first)) points.first];
    var touched = piece.isEmpty;
    void close() {
      if (piece.length > 1) pieces.add(piece);
      piece = <DrawingPoint>[];
    }

    for (var i = 0; i + 1 < points.length; i++) {
      final a = points[i];
      final b = points[i + 1];
      final dx = b.x - a.x;
      final dy = b.y - a.y;
      DrawingPoint at(double t) => DrawingPoint(a.x + dx * t, a.y + dy * t);

      // Trecho [enter, leave] do segmento que fica dentro do círculo.
      final fx = a.x - center.x;
      final fy = a.y - center.y;
      final qa = dx * dx + dy * dy;
      final qb = 2 * (fx * dx + fy * dy);
      final qc = fx * fx + fy * fy - reach * reach;
      final delta = qb * qb - 4 * qa * qc;
      var enter = 1.0;
      var leave = 0.0;
      if (qa > 0 && delta > 0) {
        enter = ((-qb - math.sqrt(delta)) / (2 * qa)).clamp(0.0, 1.0);
        leave = ((-qb + math.sqrt(delta)) / (2 * qa)).clamp(0.0, 1.0);
      }
      if (leave <= enter) {
        if (!inside(b)) piece.add(b);
        continue;
      }
      touched = true;
      if (enter > 0) piece.add(at(enter));
      close();
      if (leave < 1) piece.addAll([at(leave), b]);
    }
    close();
    if (!touched) return [this];
    return [
      for (final part in pieces)
        DrawingStroke(
          documentPath: documentPath,
          page: page,
          argb: argb,
          width: width,
          points: part,
        ),
    ];
  }

  Map<String, Object?> toJson() => {
    'documentPath': documentPath,
    'page': page,
    'color': argb,
    'width': width,
    'points': [
      for (final point in points) [point.x, point.y],
    ],
  };

  /// Lança quando o registro é inválido; o repositório o ignora.
  factory DrawingStroke.fromJson(Map<String, dynamic> json) {
    return DrawingStroke(
      documentPath: json['documentPath'] as String,
      page: json['page'] as int,
      argb: json['color'] as int,
      width: (json['width'] as num).toDouble(),
      points: [
        for (final point in json['points'] as List)
          DrawingPoint(
            ((point as List)[0] as num).toDouble(),
            (point[1] as num).toDouble(),
          ),
      ],
    );
  }
}
