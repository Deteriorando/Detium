import 'marking.dart';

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
    pieces.add(MarkingRect(left: left, top: top, right: right, bottom: bottom));
  }

  // Faixas laterais ocupam a altura inteira da origem.
  add(source.left, source.top, interLeft, source.bottom);
  add(interRight, source.top, source.right, source.bottom);
  // Faixas inferior/superior ocupam só a largura da interseção.
  add(interLeft, interBottom, interRight, source.bottom);
  add(interLeft, source.top, interRight, interTop);
  return pieces;
}
