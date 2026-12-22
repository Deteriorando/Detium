import 'dart:math' as math;

import 'package:pdfrx/pdfrx.dart';

/// Encontra o índice do caractere mais próximo de [point] (coordenadas da
/// página em pontos PDF).
///
/// Ignora os caracteres de quebra de linha (que têm retângulo degenerado) e
/// retorna `null` quando não há texto a até [maxDistance] do ponto. Sem
/// [maxDistance], usa um limite proporcional à altura mediana dos caracteres.
int? findClosestTextIndex(
  PdfPageText text,
  PdfPoint point, {
  double? maxDistance,
}) {
  if (text.charRects.isEmpty) return null;
  final fullText = text.fullText;
  final limit = maxDistance ?? _defaultMaxDistance(text);
  final limitSquared = limit * limit;
  var bestIndex = -1;
  var bestDistanceSquared = limitSquared;
  for (var i = 0; i < text.charRects.length; i++) {
    if (i < fullText.length && (fullText[i] == '\n' || fullText[i] == '\r')) {
      continue;
    }
    final distanceSquared = text.charRects[i].distanceSquaredTo(point);
    if (distanceSquared <= bestDistanceSquared) {
      bestDistanceSquared = distanceSquared;
      bestIndex = i;
    }
  }
  return bestIndex < 0 ? null : bestIndex;
}

double _defaultMaxDistance(PdfPageText text) {
  final heights = <double>[
    for (final rect in text.charRects)
      if (rect.height > 0) rect.height,
  ];
  if (heights.isEmpty) return 36;
  heights.sort();
  final median = heights[heights.length ~/ 2];
  return math.max(12, median * 2.5);
}

/// Seleciona a linha visual que contém [charIndex].
///
/// Usa as quebras de linha (`\n`/`\r\n`) produzidas pelo formatador de texto
/// do pdfrx e remove espaços nas extremidades.
PdfPageTextRange? selectLineAt(PdfPageText text, int charIndex) {
  final fullText = text.fullText;
  if (fullText.isEmpty) return null;
  final index = _normalizeIndex(fullText, charIndex);
  if (index == null) return null;
  final previousBreak = fullText.lastIndexOf('\n', index);
  final start = previousBreak < 0 ? 0 : previousBreak + 1;
  var end = fullText.indexOf('\n', index);
  if (end < 0) end = fullText.length;
  return _trimmedRange(text, start, end);
}

/// Seleciona o parágrafo que contém [charIndex].
///
/// Um parágrafo é delimitado por linha vazia, mudança de alinhamento
/// (indentação/centralização), espaçamento vertical maior que o habitual ou
/// linha anterior curta (fim de parágrafo). É uma aproximação baseada na
/// geometria dos caracteres, sem depender de marcação de parágrafo do PDF.
PdfPageTextRange? selectParagraphAt(PdfPageText text, int charIndex) {
  final fullText = text.fullText;
  if (fullText.isEmpty) return null;
  final index = _normalizeIndex(fullText, charIndex);
  if (index == null) return null;
  final lines = _splitLines(text);
  if (lines.isEmpty) return null;
  var target = -1;
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (index >= line.rawStart && index < line.rawEnd) {
      target = i;
      break;
    }
  }
  if (target < 0) return selectLineAt(text, index);
  if (lines[target].isBlank) return null;
  final metrics = _measureLines(lines);
  var first = target;
  var last = target;
  while (first > 0 && !_breaksParagraph(lines, first - 1, first, metrics)) {
    first--;
  }
  while (last + 1 < lines.length &&
      !_breaksParagraph(lines, last, last + 1, metrics)) {
    last++;
  }
  return _trimmedRange(text, lines[first].start, lines[last].end);
}

int? _normalizeIndex(String fullText, int index) {
  if (index < 0 || index >= fullText.length) return null;
  bool isBreak(int i) => fullText[i] == '\n' || fullText[i] == '\r';
  if (!isBreak(index)) return index;
  for (var distance = 1; distance <= fullText.length; distance++) {
    final left = index - distance;
    if (left >= 0 && !isBreak(left)) return left;
    final right = index + distance;
    if (right < fullText.length && !isBreak(right)) return right;
  }
  return null;
}

PdfPageTextRange? _trimmedRange(PdfPageText text, int start, int end) {
  final full = text.fullText;
  bool isSpace(int i) => full[i] == '\r' || full[i].trim().isEmpty;
  while (start < end && isSpace(start)) {
    start++;
  }
  while (end > start && isSpace(end - 1)) {
    end--;
  }
  if (start >= end) return null;
  return PdfPageTextRange(pageText: text, start: start, end: end);
}

class _TextLine {
  const _TextLine({
    required this.rawStart,
    required this.rawEnd,
    required this.start,
    required this.end,
    required this.bounds,
  });

  final int rawStart;
  final int rawEnd;
  final int start;
  final int end;
  final PdfRect? bounds;

  bool get isBlank => bounds == null;
}

List<_TextLine> _splitLines(PdfPageText text) {
  final full = text.fullText;
  final lines = <_TextLine>[];
  var rawStart = 0;
  while (rawStart <= full.length) {
    final newline = full.indexOf('\n', rawStart);
    final rawEnd = newline < 0 ? full.length : newline;
    var contentEnd = rawEnd;
    if (contentEnd > rawStart && full[contentEnd - 1] == '\r') {
      contentEnd--;
    }
    PdfRect? bounds;
    var first = -1;
    var last = -1;
    for (var i = rawStart; i < contentEnd && i < text.charRects.length; i++) {
      if (full[i].trim().isEmpty) continue;
      final rect = text.charRects[i];
      if (rect.isEmpty) continue;
      bounds = bounds == null ? rect : bounds.merge(rect);
      if (first < 0) first = i;
      last = i;
    }
    lines.add(
      _TextLine(
        rawStart: rawStart,
        rawEnd: rawEnd,
        start: bounds == null ? rawStart : first,
        end: bounds == null ? contentEnd : last + 1,
        bounds: bounds,
      ),
    );
    if (newline < 0) break;
    rawStart = newline + 1;
  }
  return lines;
}

class _PageTextMetrics {
  const _PageTextMetrics({
    required this.lineHeight,
    required this.typicalAdvance,
    required this.horizontal,
  });

  final double lineHeight;
  final double? typicalAdvance;
  final bool horizontal;
}

_PageTextMetrics _measureLines(List<_TextLine> lines) {
  final nonBlank = <_TextLine>[
    for (final line in lines)
      if (!line.isBlank) line,
  ];
  if (nonBlank.isEmpty) {
    return const _PageTextMetrics(
      lineHeight: 12,
      typicalAdvance: null,
      horizontal: true,
    );
  }
  final heights = <double>[for (final line in nonBlank) line.bounds!.height]
    ..sort();
  final medianHeight = heights[heights.length ~/ 2];
  final lineHeight = medianHeight > 0 ? medianHeight : 12.0;
  var totalWidth = 0.0;
  var totalHeight = 0.0;
  for (final line in nonBlank) {
    totalWidth += line.bounds!.width;
    totalHeight += line.bounds!.height;
  }
  final horizontal = totalWidth >= totalHeight;
  final advances = <double>[];
  for (var i = 1; i < lines.length; i++) {
    final previous = lines[i - 1];
    final next = lines[i];
    if (previous.isBlank || next.isBlank) continue;
    final p = previous.bounds!;
    final n = next.bounds!;
    final advance = horizontal
        ? ((n.top + n.bottom) - (p.top + p.bottom)).abs() / 2
        : ((n.left + n.right) - (p.left + p.right)).abs() / 2;
    if (advance > 0) advances.add(advance);
  }
  double? typicalAdvance;
  if (advances.isNotEmpty) {
    advances.sort();
    final index = ((advances.length - 1) * 0.25).floor();
    typicalAdvance = advances[index];
  }
  return _PageTextMetrics(
    lineHeight: lineHeight,
    typicalAdvance: typicalAdvance,
    horizontal: horizontal,
  );
}

bool _breaksParagraph(
  List<_TextLine> lines,
  int previousIndex,
  int nextIndex,
  _PageTextMetrics metrics,
) {
  final previous = lines[previousIndex];
  final next = lines[nextIndex];
  if (previous.isBlank || next.isBlank) return true;
  final p = previous.bounds!;
  final n = next.bounds!;
  final lineHeight = metrics.lineHeight;
  final advance = metrics.horizontal
      ? ((n.top + n.bottom) - (p.top + p.bottom)).abs() / 2
      : ((n.left + n.right) - (p.left + p.right)).abs() / 2;
  final typical = metrics.typicalAdvance;
  if (typical != null && advance > typical * 1.5 + lineHeight * 0.2) {
    return true;
  }
  if (metrics.horizontal) {
    if ((n.left - p.left).abs() > lineHeight * 0.9) return true;
  } else {
    if ((n.top - p.top).abs() > lineHeight * 0.9) return true;
  }
  // Linha anterior curta em relação à coluna: provável fim de parágrafo.
  if (metrics.horizontal) {
    var columnRight = p.right;
    for (final line in lines) {
      if (line.isBlank) continue;
      final bounds = line.bounds!;
      if ((bounds.left - p.left).abs() > lineHeight * 1.5) continue;
      if (bounds.right > columnRight) columnRight = bounds.right;
    }
    final columnWidth = columnRight - p.left;
    final shortThreshold = math.max(lineHeight * 3, columnWidth * 0.2);
    if (columnRight - p.right > shortThreshold) return true;
  }
  return false;
}
