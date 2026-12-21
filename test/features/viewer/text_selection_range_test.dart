import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart';

import 'package:detium/features/viewer/domain/selection/click_sequence.dart';
import 'package:detium/features/viewer/domain/selection/text_selection_range.dart';

PdfPageText _buildPageText(
  List<({String text, double left, double top})> lines,
) {
  final buffer = StringBuffer();
  final rects = <PdfRect>[];
  for (var l = 0; l < lines.length; l++) {
    final line = lines[l];
    if (l > 0) {
      buffer.write('\n');
      rects.add(PdfRect(line.left, line.top, line.left, line.top));
    }
    for (var i = 0; i < line.text.length; i++) {
      buffer.write(line.text[i]);
      final left = line.left + i * 6;
      rects.add(PdfRect(left, line.top, left + 5, line.top - 10));
    }
  }
  return PdfPageText(
    pageNumber: 1,
    fullText: buffer.toString(),
    charRects: rects,
    fragments: const [],
  );
}

void main() {
  group('ClickSequenceTracker', () {
    test('conta cliques próximos: 3 = linha, 4+ = parágrafo', () {
      final tracker = ClickSequenceTracker();

      expect(
        tracker.registerClick(Duration.zero, const Offset(10, 10)),
        MultiClickAction.none,
      );
      expect(
        tracker.registerClick(
          const Duration(milliseconds: 100),
          const Offset(11, 10),
        ),
        MultiClickAction.none,
      );
      expect(
        tracker.registerClick(
          const Duration(milliseconds: 200),
          const Offset(12, 10),
        ),
        MultiClickAction.selectLine,
      );
      expect(
        tracker.registerClick(
          const Duration(milliseconds: 300),
          const Offset(12, 10),
        ),
        MultiClickAction.selectParagraph,
      );
      expect(
        tracker.registerClick(
          const Duration(milliseconds: 400),
          const Offset(13, 10),
        ),
        MultiClickAction.selectParagraph,
      );
    });

    test('reinicia com intervalo ou distância grande', () {
      final tracker = ClickSequenceTracker(
        interval: const Duration(milliseconds: 500),
        maxDistance: 12,
      );

      tracker.registerClick(Duration.zero, const Offset(0, 0));
      tracker.registerClick(
        const Duration(milliseconds: 100),
        const Offset(0, 0),
      );
      expect(
        tracker.registerClick(
          const Duration(milliseconds: 700),
          const Offset(0, 0),
        ),
        MultiClickAction.none,
      );
      expect(tracker.count, 1);

      tracker.registerClick(
        const Duration(milliseconds: 800),
        const Offset(100, 0),
      );
      expect(tracker.count, 1);

      tracker.reset();
      expect(tracker.count, 0);
    });
  });

  group('selectLineAt', () {
    test('seleciona a linha visual e remove espaços das pontas', () {
      final text = _buildPageText([
        (text: 'primeira linha  ', left: 50, top: 100),
        (text: '  segunda linha', left: 50, top: 88),
      ]);

      final first = selectLineAt(text, 4);
      expect(first, isNotNull);
      expect(first!.text, 'primeira linha');

      final second = selectLineAt(text, 18);
      expect(second, isNotNull);
      expect(second!.text, 'segunda linha');
    });

    test('retorna null para texto vazio ou índice inválido', () {
      final empty = PdfPageText(
        pageNumber: 1,
        fullText: '',
        charRects: const [],
        fragments: const [],
      );
      expect(selectLineAt(empty, 0), isNull);
      expect(selectLineAt(empty, -1), isNull);

      final text = _buildPageText([(text: 'abc', left: 0, top: 10)]);
      expect(selectLineAt(text, 99), isNull);
    });
  });

  group('selectParagraphAt', () {
    test('agrupa linhas contíguas e separa por indentação', () {
      final text = _buildPageText([
        (text: 'abcdefghij', left: 50, top: 100),
        (text: 'klmnopqrst', left: 50, top: 88),
        (text: 'uvwxyzabcd', left: 62, top: 76),
        (text: 'efghijklmn', left: 62, top: 64),
      ]);

      final first = selectParagraphAt(text, 12);
      expect(first, isNotNull);
      expect(first!.text, 'abcdefghij\nklmnopqrst');
      expect(first.start, 0);
      expect(first.end, 21);

      final second = selectParagraphAt(text, 23);
      expect(second, isNotNull);
      expect(second!.text, 'uvwxyzabcd\nefghijklmn');
      expect(second.start, 22);
      expect(second.end, 43);
    });

    test('quebra parágrafo em linha vazia', () {
      final text = _buildPageText([
        (text: 'aa', left: 50, top: 100),
        (text: 'bb', left: 50, top: 88),
        (text: '', left: 50, top: 76),
        (text: 'cc', left: 50, top: 64),
        (text: 'dd', left: 50, top: 52),
      ]);

      final first = selectParagraphAt(text, 0);
      expect(first, isNotNull);
      expect(first!.text, 'aa\nbb');

      final second = selectParagraphAt(text, text.fullText.indexOf('dd'));
      expect(second, isNotNull);
      expect(second!.text, 'cc\ndd');
    });
  });

  group('findClosestTextIndex', () {
    test('encontra o caractere mais próximo dentro do limite', () {
      final text = _buildPageText([
        (text: 'abcde', left: 50, top: 100),
        (text: 'fghij', left: 50, top: 88),
      ]);

      expect(findClosestTextIndex(text, const PdfPoint(52, 82)), 6);
      expect(findClosestTextIndex(text, const PdfPoint(500, 500)), isNull);
      expect(
        findClosestTextIndex(
          text,
          const PdfPoint(500, 500),
          maxDistance: 1000,
        ),
        isNotNull,
      );
    });
  });
}
