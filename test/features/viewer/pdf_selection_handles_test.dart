import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import 'package:detium/features/viewer/domain/pdf_engine.dart';
import 'package:detium/features/viewer/domain/selection_handle_shape.dart';
import 'package:detium/features/viewer/presentation/render/pdf_selection_handles.dart';
import 'package:detium/features/viewer/presentation/selection/pdf_selection_controller.dart';

class _FakeViewerController extends PdfViewerController {
  _FakeViewerController({this.documentOffset = Offset.zero});

  final Offset documentOffset;

  @override
  bool get isReady => true;

  @override
  Offset? globalToDocument(Offset global) => global + documentOffset;

  @override
  FutureOr<T?> useDocument<T>(
    FutureOr<T> Function(PdfDocument document) task, {
    bool ensureLoaded = true,
    Completer? cancelLoading,
  }) => null;
}

class _RecordingSelectionController extends PdfSelectionController {
  _RecordingSelectionController(PdfEngine engine)
    : super(engine: engine, onMessage: (_) {});

  final notedPointers = <int>[];
  final dragStarts = <({PdfTextSelectionAnchor anchor, Offset document})>[];
  final dragUpdates = <Offset>[];
  int dragEnds = 0;

  @override
  void notePointerOnContextMenu(int pointer) {
    notedPointers.add(pointer);
    super.notePointerOnContextMenu(pointer);
  }

  @override
  void beginSelectionHandleDrag(
    PdfTextSelectionAnchor anchor,
    Offset documentPosition,
  ) {
    dragStarts.add((anchor: anchor, document: documentPosition));
  }

  @override
  void updateSelectionHandleDrag(Offset documentPosition) {
    dragUpdates.add(documentPosition);
  }

  @override
  void endSelectionHandleDrag() {
    dragEnds++;
  }
}

const _pageText = PdfPageText(
  pageNumber: 1,
  fullText: 'AB',
  charRects: [],
  fragments: [],
);

PdfTextSelectionAnchor _anchor(
  Rect rect,
  PdfTextSelectionAnchorType type, {
  PdfTextDirection direction = PdfTextDirection.ltr,
}) {
  return PdfTextSelectionAnchor(rect, direction, type, _pageText, 0);
}

void main() {
  testWidgets('sobreposição posiciona as duas alças LTR como o pdfrx', (
    tester,
  ) async {
    final engine = PdfEngine();
    addTearDown(engine.dispose);
    final selection = _RecordingSelectionController(engine);
    addTearDown(selection.dispose);
    final controller = _FakeViewerController();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 300,
            child: PdfSelectionHandleOverlay(
              selection: selection,
              controller: controller,
              shape: PdfSelectionHandleShape.circular,
              anchorA: _anchor(
                const Rect.fromLTWH(100, 200, 10, 12),
                PdfTextSelectionAnchorType.a,
              ),
              anchorB: _anchor(
                const Rect.fromLTWH(140, 230, 12, 14),
                PdfTextSelectionAnchorType.b,
              ),
              rectA: const Rect.fromLTWH(50, 60, 10, 12),
              rectB: const Rect.fromLTWH(90, 80, 12, 14),
              viewSize: const Size(400, 300),
            ),
          ),
        ),
      ),
    );

    final handleA = find.byKey(const ValueKey('selection-handle-a'));
    final handleB = find.byKey(const ValueKey('selection-handle-b'));
    expect(handleA, findsOneWidget);
    expect(handleB, findsOneWidget);

    final rectA = tester.getRect(handleA);
    final rectB = tester.getRect(handleB);
    expect(rectA.size, const Size(30, 30));
    expect(rectB.size, const Size(30, 30));
    // Alça A fica acima/esquerda do início do trecho; B abaixo/direita do fim.
    expect(rectA.bottomRight, const Offset(50, 60));
    expect(rectB.topLeft, const Offset(102, 94));
  });

  testWidgets('sobreposição posiciona as alças RTL e triangulares', (
    tester,
  ) async {
    final engine = PdfEngine();
    addTearDown(engine.dispose);
    final selection = _RecordingSelectionController(engine);
    addTearDown(selection.dispose);
    final controller = _FakeViewerController();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 300,
            child: PdfSelectionHandleOverlay(
              selection: selection,
              controller: controller,
              shape: PdfSelectionHandleShape.triangular,
              anchorA: _anchor(
                const Rect.fromLTWH(100, 200, 10, 12),
                PdfTextSelectionAnchorType.a,
                direction: PdfTextDirection.rtl,
              ),
              anchorB: _anchor(
                const Rect.fromLTWH(140, 230, 12, 14),
                PdfTextSelectionAnchorType.b,
                direction: PdfTextDirection.rtl,
              ),
              rectA: const Rect.fromLTWH(50, 60, 10, 12),
              rectB: const Rect.fromLTWH(90, 80, 12, 14),
              viewSize: const Size(400, 300),
            ),
          ),
        ),
      ),
    );

    final rectA = tester.getRect(
      find.byKey(const ValueKey('selection-handle-a')),
    );
    final rectB = tester.getRect(
      find.byKey(const ValueKey('selection-handle-b')),
    );
    // Em RTL, A fica abaixo/direita da borda direita do primeiro caractere e
    // B acima/esquerda da borda esquerda do último.
    expect(rectA.bottomLeft, const Offset(60, 60));
    expect(rectB.topRight, const Offset(90, 94));
  });

  testWidgets(
    'arrastar alça converte posições globais em documento e encerra o gesto',
    (tester) async {
      final engine = PdfEngine();
      addTearDown(engine.dispose);
      final selection = _RecordingSelectionController(engine);
      addTearDown(selection.dispose);
      final controller = _FakeViewerController(
        documentOffset: const Offset(1000, 2000),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 300,
              child: PdfSelectionHandleOverlay(
                selection: selection,
                controller: controller,
                shape: PdfSelectionHandleShape.square,
                anchorA: _anchor(
                  const Rect.fromLTWH(100, 200, 10, 12),
                  PdfTextSelectionAnchorType.a,
                ),
                anchorB: _anchor(
                  const Rect.fromLTWH(140, 230, 12, 14),
                  PdfTextSelectionAnchorType.b,
                ),
                rectA: const Rect.fromLTWH(50, 60, 10, 12),
                rectB: const Rect.fromLTWH(90, 80, 12, 14),
                viewSize: const Size(400, 300),
              ),
            ),
          ),
        ),
      );

      final handle = find.byKey(const ValueKey('selection-handle-a'));
      final start = tester.getCenter(handle);
      final gesture = await tester.startGesture(
        start,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump();
      await gesture.moveBy(const Offset(40, 30));
      await tester.pump();
      await gesture.up();
      await tester.pump();

      expect(selection.notedPointers, isNotEmpty);
      expect(selection.dragStarts, hasLength(1));
      expect(
        selection.dragStarts.single.anchor.type,
        PdfTextSelectionAnchorType.a,
      );
      expect(
        selection.dragStarts.single.document,
        start + const Offset(1000, 2000),
      );
      expect(selection.dragUpdates, isNotEmpty);
      expect(selection.dragUpdates.last.dx, greaterThan(start.dx + 1000));
      expect(selection.dragEnds, 1);
    },
  );
}
