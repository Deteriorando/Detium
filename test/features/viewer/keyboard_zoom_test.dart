import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:detium/features/viewer/domain/pdf_engine.dart';
import 'package:detium/features/viewer/presentation/input/keyboard_zoom.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late PdfEngine engine;

  setUp(() async {
    engine = PdfEngine();
    final dir = await Directory.systemTemp.createTemp('detium_keyboard_test_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/livro.pdf');
    await file.writeAsBytes(const []);

    // Garante um documento aberto (sem renderizar) e baseZoom = 1.0.
    await engine.loadFilePath(file.path);
    engine.onDocumentLoaded(10);
    await Future<void>.delayed(Duration.zero);
  });

  tearDown(() => engine.dispose());

  test('atalhos de zoom seguem passos e limites da engine', () {
    bool withModifier() => true;

    // Sem Ctrl/Cmd não é atalho de zoom.
    expect(
      handleZoomShortcut(
        engine,
        LogicalKeyboardKey.equal,
        modifierPressed: () => false,
      ),
      isFalse,
    );
    expect(engine.zoomLabel, '100%');

    expect(
      handleZoomShortcut(
        engine,
        LogicalKeyboardKey.equal,
        modifierPressed: withModifier,
      ),
      isTrue,
    );
    expect(engine.zoomLevel, 1.25);
    expect(engine.zoomLabel, '125%');

    // Repete até o teto de 300% e confirma que não passa dele.
    for (var i = 0; i < 10; i++) {
      expect(
        handleZoomShortcut(
          engine,
          LogicalKeyboardKey.equal,
          modifierPressed: withModifier,
        ),
        isTrue,
      );
    }
    expect(engine.zoomLevel, PdfEngine.maxZoom);
    expect(engine.zoomLabel, '300%');

    expect(
      handleZoomShortcut(
        engine,
        LogicalKeyboardKey.minus,
        modifierPressed: withModifier,
      ),
      isTrue,
    );
    expect(engine.zoomLevel, 2.75);
    expect(engine.zoomLabel, '275%');

    // Ctrl+0 volta para 100%, e não desce abaixo disso.
    expect(
      handleZoomShortcut(
        engine,
        LogicalKeyboardKey.digit0,
        modifierPressed: withModifier,
      ),
      isTrue,
    );
    expect(engine.zoomLevel, PdfEngine.minZoom);
    expect(engine.zoomLabel, '100%');

    for (var i = 0; i < 5; i++) {
      expect(
        handleZoomShortcut(
          engine,
          LogicalKeyboardKey.minus,
          modifierPressed: withModifier,
        ),
        isTrue,
      );
    }
    expect(engine.zoomLevel, PdfEngine.minZoom);

    // Teclas do teclado numérico e '+' também funcionam.
    expect(
      handleZoomShortcut(
        engine,
        LogicalKeyboardKey.numpadAdd,
        modifierPressed: withModifier,
      ),
      isTrue,
    );
    expect(engine.zoomLabel, '125%');
    expect(
      handleZoomShortcut(
        engine,
        LogicalKeyboardKey.numpadSubtract,
        modifierPressed: withModifier,
      ),
      isTrue,
    );
    expect(engine.zoomLabel, '100%');
    expect(
      handleZoomShortcut(
        engine,
        LogicalKeyboardKey.add,
        modifierPressed: withModifier,
      ),
      isTrue,
    );
    expect(engine.zoomLabel, '125%');

    // Teclas sem função de zoom não são consumidas.
    expect(
      handleZoomShortcut(
        engine,
        LogicalKeyboardKey.keyA,
        modifierPressed: withModifier,
      ),
      isFalse,
    );
  });

  test('atalhos são ignorados sem documento aberto', () {
    final emptyEngine = PdfEngine();
    addTearDown(emptyEngine.dispose);

    expect(
      handleZoomShortcut(
        emptyEngine,
        LogicalKeyboardKey.equal,
        modifierPressed: () => true,
      ),
      isTrue,
    );
    expect(emptyEngine.zoomLabel, '100%');
  });
}
