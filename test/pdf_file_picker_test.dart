import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:detium/features/viewer/data/pdf_file_picker.dart';
import 'package:detium/features/viewer/domain/pdf_selection.dart';

void main() {
  test('validatePdfPath aceita um PDF existente e não vazio', () async {
    final dir = await Directory.systemTemp.createTemp('detium_picker_test_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/livro.pdf');
    await file.writeAsBytes(const [1, 2, 3]);

    final result = await validatePdfPath(file.path);

    expect(result, isA<PdfSelectionSuccess>());
    final success = result as PdfSelectionSuccess;
    expect(success.name, 'livro.pdf');
    expect(success.path, file.path);
    expect(success.bytes, isNull);
  });

  test(
    'validatePdfPath rejeita arquivo inexistente, vazio ou não PDF',
    () async {
      final dir = await Directory.systemTemp.createTemp('detium_picker_test_');
      addTearDown(() => dir.delete(recursive: true));

      final missing = await validatePdfPath('${dir.path}/sumido.pdf');
      expect(missing, isA<PdfSelectionFailure>());
      expect(
        (missing as PdfSelectionFailure).message,
        contains('não encontrado'),
      );

      final emptyFile = File('${dir.path}/vazio.pdf');
      await emptyFile.writeAsBytes(const []);
      final empty = await validatePdfPath(emptyFile.path);
      expect(empty, isA<PdfSelectionFailure>());
      expect((empty as PdfSelectionFailure).message, contains('vazio'));

      final notPdf = File('${dir.path}/nota.txt');
      await notPdf.writeAsString('texto');
      final wrongExtension = await validatePdfPath(notPdf.path);
      expect(wrongExtension, isA<PdfSelectionFailure>());
      expect(
        (wrongExtension as PdfSelectionFailure).message,
        contains('não é um PDF'),
      );
    },
  );

  test('validatePdfBytes exige bytes não vazios', () {
    expect(validatePdfBytes(null, name: 'a.pdf'), isA<PdfSelectionFailure>());
    expect(
      validatePdfBytes(Uint8List(0), name: 'a.pdf'),
      isA<PdfSelectionFailure>(),
    );

    final bytes = Uint8List.fromList(const [1, 2, 3]);
    final result = validatePdfBytes(bytes, name: 'a.pdf');
    expect(result, isA<PdfSelectionSuccess>());
    final success = result as PdfSelectionSuccess;
    expect(success.name, 'a.pdf');
    expect(success.bytes, same(bytes));
  });
}
