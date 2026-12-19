import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart';

import 'package:detium/features/viewer/domain/pdf_engine.dart';
import 'package:detium/features/viewer/presentation/selection/pdf_selection_controller.dart';
import 'package:detium/features/viewer/presentation/pdf_viewer_key_handler.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late PdfEngine engine;

  setUp(() => engine = PdfEngine());
  tearDown(() => engine.dispose());

  test('ações de seleção são seguras sem documento aberto', () async {
    final messages = <String>[];
    final controller = PdfSelectionController(
      engine: engine,
      onMessage: messages.add,
    );

    expect(controller.clearSelection(), isFalse);
    await controller.copySelection();
    expect(await controller.selectedText(), isNull);
    expect(await controller.selectedMarkup(), isNull);
    controller.selectAll();

    controller.handlePointerDown(
      PointerDownEvent(
        pointer: 1,
        position: Offset.zero,
        buttons: kPrimaryButton,
      ),
    );

    final details = PdfViewerGeneralTapHandlerDetails(
      localPosition: Offset.zero,
      documentPosition: Offset.zero,
      type: PdfViewerGeneralTapType.tap,
      tapOn: PdfViewerPart.background,
    );
    expect(controller.handleGeneralTap(engine.pdfViewerController, details), isFalse);
    expect(messages, isEmpty);

    controller.dispose();
    await controller.copySelection();
  });

  test('atalhos sem modificador e Esc sem seleção não são consumidos', () {
    final controller = PdfSelectionController(
      engine: engine,
      onMessage: (_) {},
    );
    addTearDown(controller.dispose);
    final handler = PdfViewerKeyHandler(engine: engine, selection: controller);

    expect(handler.handleKey(LogicalKeyboardKey.keyC, true), isNull);
    expect(handler.handleKey(LogicalKeyboardKey.keyA, true), isNull);
    expect(handler.handleKey(LogicalKeyboardKey.escape, false), isTrue);
    expect(handler.handleKey(LogicalKeyboardKey.escape, true), isNull);
  });
}
