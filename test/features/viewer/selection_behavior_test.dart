import 'package:flutter_test/flutter_test.dart';

import 'package:detium/features/viewer/domain/selection_behavior.dart';
import 'package:detium/features/viewer/domain/selection_handle_shape.dart';

void main() {
  test('desktop usa o comportamento padrão quando a seleção avançada está desligada', () {
    final behavior = PdfSelectionBehavior.resolve(
      advancedSelection: false,
      forceAdvanced: false,
      handleShape: PdfSelectionHandleShape.square,
    );

    expect(behavior, const PdfSelectionBehavior.standard());
    expect(behavior.advanced, isFalse);
    expect(behavior.usesCompactContextMenu, isFalse);
    expect(behavior.handleShape, isNull);
  });

  test('desktop ativa o comportamento avançado quando configurado', () {
    final behavior = PdfSelectionBehavior.resolve(
      advancedSelection: true,
      forceAdvanced: false,
      handleShape: PdfSelectionHandleShape.triangular,
    );

    expect(behavior.advanced, isTrue);
    expect(behavior.usesCompactContextMenu, isTrue);
    expect(behavior.handleShape, PdfSelectionHandleShape.triangular);
  });

  test('mobile mantém a seleção avançada sempre ativa', () {
    final behavior = PdfSelectionBehavior.resolve(
      advancedSelection: false,
      forceAdvanced: true,
      handleShape: PdfSelectionHandleShape.circular,
    );

    expect(behavior.advanced, isTrue);
    expect(behavior.usesCompactContextMenu, isTrue);
    expect(behavior.handleShape, PdfSelectionHandleShape.circular);
  });
}
