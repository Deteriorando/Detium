import 'package:pdfrx/pdfrx.dart';

/// Trecho de uma seleção de texto em uma página do PDF.
///
/// Os retângulos estão em coordenadas da página (`PdfRect`), o que permite
/// desenhar marcações alinhadas em qualquer nível de zoom.
class SelectionSpan {
  const SelectionSpan({required this.page, required this.rects});

  /// Página do PDF (1-based).
  final int page;

  /// Retângulos que cobrem o texto selecionado na página.
  final List<PdfRect> rects;
}

/// Texto selecionado e sua geometria, usados por anotações e marcações.
class SelectionMarkup {
  const SelectionMarkup({required this.text, required this.spans});

  /// Texto selecionado, já sem espaços nas pontas.
  final String text;

  /// Geometria por página.
  final List<SelectionSpan> spans;

  /// Primeira página com geometria; usada como página principal.
  int get page => spans.isEmpty ? 1 : spans.first.page;

  /// Constrói a marcação a partir dos intervalos devolvidos pelo pdfrx.
  ///
  /// Retorna `null` quando não há intervalos ou o texto resultante é vazio.
  static SelectionMarkup? fromRanges(
    Iterable<PdfPageTextRange> ranges,
  ) {
    final list = ranges.toList(growable: false);
    if (list.isEmpty) return null;
    final spans = <SelectionSpan>[];
    for (final range in list) {
      final rects = <PdfRect>[
        for (final fragment in range.enumerateFragmentBoundingRects())
          if (fragment.bounds.isNotEmpty) fragment.bounds,
      ];
      if (rects.isNotEmpty) {
        spans.add(SelectionSpan(page: range.pageNumber, rects: rects));
      }
    }
    final text = list.map((range) => range.text).join().trim();
    if (text.isEmpty) return null;
    return SelectionMarkup(
      text: text,
      spans: List<SelectionSpan>.unmodifiable(spans),
    );
  }
}
