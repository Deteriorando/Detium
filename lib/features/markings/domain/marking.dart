import 'package:flutter/foundation.dart' show listEquals;

/// Modo de criação de uma marcação.
///
/// O modo fica salvo no JSON para que o app possa distinguir uma marcação
/// livre de uma marcação criada junto de uma anotação.
enum MarkingMode {
  /// Marcação livre: criada pelo botão **Marcar** sem exigir anotação.
  free,

  /// Marcação vinculada a uma anotação de texto.
  annotation;

  /// Reconstrói o modo salvo no JSON.
  static MarkingMode fromJson(Object? value) {
    return switch (value) {
      'free' => MarkingMode.free,
      'annotation' => MarkingMode.annotation,
      _ => throw const FormatException('Modo de marcação inválido.'),
    };
  }
}

/// Cores previstas para o marca-texto.
///
/// A interface ainda não oferece escolha de cor: todas as marcações novas usam
/// [MarkingColor.yellow]. O campo já existe no modelo e no JSON para que a
/// seleção de cores possa ser adicionada sem migração de dados.
enum MarkingColor {
  yellow(0x66FFEB3B),
  green(0x6634A853),
  blue(0x663B82F6),
  pink(0x66EC4899);

  const MarkingColor(this.argb);

  /// Cor ARGB usada pelo `Canvas` ao desenhar a marcação.
  final int argb;

  /// Reconstrói a cor salva no JSON; valores desconhecidos caem no amarelo.
  static MarkingColor fromJson(Object? value) {
    for (final color in values) {
      if (color.name == value) return color;
    }
    return MarkingColor.yellow;
  }
}

/// Retângulo de uma marcação em coordenadas da página PDF.
///
/// Os valores são os mesmos usados pelo `pdfrx` (`top` é maior que `bottom`,
/// com a origem no canto inferior esquerdo da página). Guardar a geometria em
/// coordenadas do PDF mantém a marcação alinhada em qualquer zoom.
class MarkingRect {
  const MarkingRect({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final double left;
  final double top;
  final double right;
  final double bottom;

  bool get isValid =>
      left.isFinite &&
      top.isFinite &&
      right.isFinite &&
      bottom.isFinite &&
      left < right &&
      bottom < top;

  Map<String, Object?> toJson() {
    return {'left': left, 'top': top, 'right': right, 'bottom': bottom};
  }

  factory MarkingRect.fromJson(Map<String, dynamic> json) {
    final left = json['left'];
    final top = json['top'];
    final right = json['right'];
    final bottom = json['bottom'];
    if (left is! num || top is! num || right is! num || bottom is! num) {
      throw const FormatException('Retângulo de marcação inválido.');
    }
    final rect = MarkingRect(
      left: left.toDouble(),
      top: top.toDouble(),
      right: right.toDouble(),
      bottom: bottom.toDouble(),
    );
    if (!rect.isValid) {
      throw const FormatException('Retângulo de marcação sem área.');
    }
    return rect;
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is MarkingRect &&
            other.left == left &&
            other.top == top &&
            other.right == right &&
            other.bottom == bottom;
  }

  @override
  int get hashCode => Object.hash(left, top, right, bottom);
}

/// Trecho de uma marcação em uma página específica.
class MarkingSpan {
  const MarkingSpan({required this.page, required this.rects});

  /// Página do PDF (1-based).
  final int page;

  /// Retângulos que cobrem o trecho selecionado na página.
  final List<MarkingRect> rects;

  Map<String, Object?> toJson() {
    return {
      'page': page,
      'rects': [for (final rect in rects) rect.toJson()],
    };
  }

  factory MarkingSpan.fromJson(Map<String, dynamic> json) {
    final pageRaw = json['page'];
    final rectsRaw = json['rects'];
    if (pageRaw is! num || rectsRaw is! List) {
      throw const FormatException('Trecho de marcação inválido.');
    }

    final rects = <MarkingRect>[];
    for (final item in rectsRaw) {
      try {
        final map = item is Map<String, dynamic>
            ? item
            : (item is Map ? Map<String, dynamic>.from(item) : null);
        if (map == null) continue;
        rects.add(MarkingRect.fromJson(map));
      } on FormatException {
        // Um retângulo inválido não invalida o trecho inteiro.
      }
    }

    return MarkingSpan(
      page: pageRaw.toInt() < 1 ? 1 : pageRaw.toInt(),
      rects: List<MarkingRect>.unmodifiable(rects),
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is MarkingSpan &&
            other.page == page &&
            listEquals(other.rects, rects);
  }

  @override
  int get hashCode => Object.hash(page, Object.hashAll(rects));
}

/// Margem (em pontos do PDF) para tolerar pequenas diferenças de
/// arredondamento entre a seleção atual e a marcação já salva.
const double _markingCoverTolerance = 1.0;

/// Verifica, caractere a caractere, se uma seleção já está marcada.
///
/// A seleção é considerada repetida quando as duas condições valem juntas:
/// 1. os caracteres do texto selecionado (ignorando espaços e quebras) são
///    iguais ou um trecho contíguo dos caracteres de uma marcação existente;
/// 2. todos os retângulos da seleção estão contidos nos retângulos dessa
///    marcação, na mesma página — assim a mesma palavra em outro lugar do
///    documento ainda pode ser marcada.
bool isSelectionAlreadyMarked({
  required String text,
  required List<MarkingSpan> spans,
  required Iterable<Marking> existing,
}) {
  final candidate = _charactersWithoutWhitespace(text);
  if (candidate.isEmpty || !spans.any((span) => span.rects.isNotEmpty)) {
    return false;
  }

  for (final marking in existing) {
    final marked = _charactersWithoutWhitespace(marking.text);
    if (!_containsCharacters(marked, candidate)) continue;
    if (_geometryCovered(spans, marking.spans)) return true;
  }
  return false;
}

/// Devolve a marcação existente que tem exatamente os mesmos caracteres da
/// seleção (ignorando espaços) e cobre toda a sua geometria; ou `null` se
/// nenhuma corresponder. Usado para alternar uma marcação livre ao clicar de
/// novo no mesmo trecho.
Marking? findMatchingMarking({
  required String text,
  required List<MarkingSpan> spans,
  required Iterable<Marking> existing,
}) {
  final candidate = _charactersWithoutWhitespace(text);
  if (candidate.isEmpty || !spans.any((span) => span.rects.isNotEmpty)) {
    return null;
  }

  for (final marking in existing) {
    final marked = _charactersWithoutWhitespace(marking.text);
    if (!listEquals(marked, candidate)) continue;
    if (_geometryCovered(spans, marking.spans)) return marking;
  }
  return null;
}

List<int> _charactersWithoutWhitespace(String text) {
  final compact = text.replaceAll(RegExp(r'\s+', unicode: true), '');
  return compact.runes.toList(growable: false);
}

/// True quando [candidate] aparece em [marked], caractere a caractere, na
/// mesma ordem.
bool _containsCharacters(List<int> marked, List<int> candidate) {
  if (candidate.isEmpty || candidate.length > marked.length) return false;
  for (var start = 0; start + candidate.length <= marked.length; start++) {
    var matches = true;
    for (var i = 0; i < candidate.length; i++) {
      if (marked[start + i] != candidate[i]) {
        matches = false;
        break;
      }
    }
    if (matches) return true;
  }
  return false;
}

bool _geometryCovered(
  List<MarkingSpan> candidate,
  List<MarkingSpan> existing,
) {
  for (final span in candidate) {
    if (span.rects.isEmpty) continue;
    final markedRects = <MarkingRect>[
      for (final marked in existing)
        if (marked.page == span.page) ...marked.rects,
    ];
    if (markedRects.isEmpty) return false;
    for (final rect in span.rects) {
      if (!markedRects.any((marked) => _rectCovers(marked, rect))) {
        return false;
      }
    }
  }
  return true;
}

bool _rectCovers(MarkingRect outer, MarkingRect inner) {
  return inner.left >= outer.left - _markingCoverTolerance &&
      inner.right <= outer.right + _markingCoverTolerance &&
      inner.bottom >= outer.bottom - _markingCoverTolerance &&
      inner.top <= outer.top + _markingCoverTolerance;
}

/// Menor retângulo (em pontos do PDF) que ainda vale a pena pintar depois de
/// remover as áreas já marcadas. Evita fatias residuais de arredondamento.
const double _markingMinimumPieceSize = 0.5;

/// Remove da seleção os retângulos já cobertos por marcações existentes.
///
/// O resultado contém apenas as áreas ainda não marcadas, por página. Se toda a
/// seleção já estiver coberta, devolve uma lista vazia — o app usa isso para
/// ignorar os "quadrados" já marcados e não pintar duas vezes a mesma região.
List<MarkingSpan> subtractMarkedAreas({
  required List<MarkingSpan> selection,
  required Iterable<Marking> existing,
}) {
  final existingByPage = <int, List<MarkingRect>>{};
  for (final marking in existing) {
    for (final span in marking.spans) {
      if (span.rects.isEmpty) continue;
      (existingByPage[span.page] ??= <MarkingRect>[]).addAll(span.rects);
    }
  }

  final result = <MarkingSpan>[];
  for (final span in selection) {
    var pieces = List<MarkingRect>.of(span.rects);
    final cuts = existingByPage[span.page];
    if (cuts != null) {
      for (final cut in cuts) {
        if (pieces.isEmpty) break;
        final next = <MarkingRect>[];
        for (final piece in pieces) {
          next.addAll(_subtractRect(piece, cut));
        }
        pieces = next;
      }
    }
    if (pieces.isNotEmpty) {
      result.add(
        MarkingSpan(page: span.page, rects: List.unmodifiable(pieces)),
      );
    }
  }
  return List.unmodifiable(result);
}

/// Subtrai [cut] de [source], devolvendo até quatro retângulos disjuntos que
/// cobrem exatamente a parte restante (esquerda, direita, baixo e cima).
List<MarkingRect> _subtractRect(MarkingRect source, MarkingRect cut) {
  final interLeft = source.left > cut.left ? source.left : cut.left;
  final interRight = source.right < cut.right ? source.right : cut.right;
  final interBottom = source.bottom > cut.bottom ? source.bottom : cut.bottom;
  final interTop = source.top < cut.top ? source.top : cut.top;

  // Sem interseção: nada a remover.
  if (interLeft >= interRight || interBottom >= interTop) return [source];

  final pieces = <MarkingRect>[];
  void add(double left, double top, double right, double bottom) {
    if (right - left < _markingMinimumPieceSize ||
        top - bottom < _markingMinimumPieceSize) {
      return;
    }
    pieces.add(
      MarkingRect(left: left, top: top, right: right, bottom: bottom),
    );
  }

  // Faixas laterais ocupam a altura inteira da origem.
  add(source.left, source.top, interLeft, source.bottom);
  add(interRight, source.top, source.right, source.bottom);
  // Faixas inferior/superior ocupam só a largura da interseção.
  add(interLeft, interBottom, interRight, source.bottom);
  add(interLeft, source.top, interRight, interTop);
  return pieces;
}

/// Uma marcação (marca-texto) salva pelo usuário.
///
/// A mesma estrutura atende aos dois modos:
/// - [MarkingMode.free]: criada pelo botão **Marcar**, sem anotação;
/// - [MarkingMode.annotation]: criada junto de uma anotação e ligada por
///   [annotationId].
class Marking {
  const Marking({
    required this.id,
    required this.documentPath,
    required this.documentName,
    required this.mode,
    this.annotationId,
    required this.text,
    required this.page,
    required this.color,
    required this.spans,
    required this.createdAt,
  });

  /// Identificador único gerado na criação.
  final String id;

  /// Caminho local do PDF marcado.
  final String documentPath;

  /// Nome exibido do documento.
  final String documentName;

  /// Modo que originou a marcação.
  final MarkingMode mode;

  /// Anotação vinculada quando [mode] é [MarkingMode.annotation].
  final String? annotationId;

  /// Texto selecionado no momento da marcação.
  final String text;

  /// Página principal da marcação (a primeira com retângulos).
  final int page;

  /// Cor prevista para o marca-texto.
  final MarkingColor color;

  /// Geometria por página, em coordenadas do PDF.
  final List<MarkingSpan> spans;

  /// Horário fixo da criação.
  final DateTime createdAt;

  /// True quando a marcação foi criada junto de uma anotação.
  bool get isLinkedToAnnotation =>
      mode == MarkingMode.annotation && annotationId != null;

  /// Primeira página com geometria; usa [page] quando não há trechos.
  int get firstPage => spans.isEmpty ? page : spans.first.page;

  /// Serializa a marcação para o arquivo JSON.
  Map<String, Object?> toJson() {
    return {
      'id': id,
      'documentPath': documentPath,
      'documentName': documentName,
      'mode': mode.name,
      if (annotationId != null) 'annotationId': annotationId,
      'text': text,
      'page': page,
      'color': color.name,
      'spans': [for (final span in spans) span.toJson()],
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Reconstrói uma marcação salva em JSON.
  ///
  /// Lança [FormatException] quando campos obrigatórios faltam ou estão em
  /// formato inválido; o repositório ignora o registro problemático.
  factory Marking.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final documentPath = json['documentPath'];
    final documentName = json['documentName'];
    final text = json['text'];
    final pageRaw = json['page'];
    final createdAtRaw = json['createdAt'];
    final annotationId = json['annotationId'];

    if (id is! String ||
        id.isEmpty ||
        documentPath is! String ||
        documentName is! String ||
        text is! String ||
        pageRaw is! num ||
        createdAtRaw is! String ||
        (annotationId != null && annotationId is! String)) {
      throw const FormatException('Campos obrigatórios ausentes ou inválidos.');
    }

    final createdAt = DateTime.tryParse(createdAtRaw);
    if (createdAt == null) {
      throw const FormatException('Data de criação inválida.');
    }

    final spans = <MarkingSpan>[];
    final spansRaw = json['spans'];
    if (spansRaw is List) {
      for (final item in spansRaw) {
        try {
          final map = item is Map<String, dynamic>
              ? item
              : (item is Map ? Map<String, dynamic>.from(item) : null);
          if (map == null) continue;
          spans.add(MarkingSpan.fromJson(map));
        } on FormatException {
          // Um trecho inválido é ignorado sem perder a marcação.
        }
      }
    }

    final page = pageRaw.toInt();
    return Marking(
      id: id,
      documentPath: documentPath,
      documentName: documentName,
      mode: MarkingMode.fromJson(json['mode']),
      annotationId: annotationId as String?,
      text: text,
      page: page < 1 ? 1 : page,
      color: MarkingColor.fromJson(json['color']),
      spans: List<MarkingSpan>.unmodifiable(spans),
      createdAt: createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is Marking &&
            other.id == id &&
            other.documentPath == documentPath &&
            other.documentName == documentName &&
            other.mode == mode &&
            other.annotationId == annotationId &&
            other.text == text &&
            other.page == page &&
            other.color == color &&
            listEquals(other.spans, spans) &&
            other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    documentPath,
    documentName,
    mode,
    annotationId,
    text,
    page,
    color,
    Object.hashAll(spans),
    createdAt,
  );

  @override
  String toString() {
    return 'Marking(id: $id, documentPath: $documentPath, mode: $mode, '
        'page: $page, spans: ${spans.length})';
  }
}
