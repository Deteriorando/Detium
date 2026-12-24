import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;

import 'marking.dart';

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

/// True quando a seleção cai sobre a [marking]: mesma página, alguma largura
/// em comum e mais da metade da altura da linha, para não pegar a vizinha.
bool selectionTouchesMarking(List<MarkingSpan> spans, Marking marking) {
  for (final span in spans) {
    for (final marked in marking.spans) {
      if (marked.page != span.page) continue;
      for (final a in span.rects) {
        for (final b in marked.rects) {
          final width = math.min(a.right, b.right) - math.max(a.left, b.left);
          final height = math.min(a.top, b.top) - math.max(a.bottom, b.bottom);
          final line = math.min(a.top - a.bottom, b.top - b.bottom);
          if (width > _markingCoverTolerance && height > line / 2) return true;
        }
      }
    }
  }
  return false;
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

bool _geometryCovered(List<MarkingSpan> candidate, List<MarkingSpan> existing) {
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
