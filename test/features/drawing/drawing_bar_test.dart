import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:detium/features/drawing/domain/drawing_bar_side.dart';
import 'package:detium/features/drawing/domain/drawing_controller.dart';
import 'package:detium/features/drawing/domain/drawing_stroke.dart';
import 'package:detium/features/drawing/domain/drawings_repository.dart';
import 'package:detium/features/drawing/presentation/drawing_scope.dart';
import 'package:detium/features/viewer/domain/pdf_engine.dart';
import 'package:detium/features/viewer/domain/pdf_selection.dart';
import 'package:detium/features/viewer/domain/pdf_tool.dart';
import 'package:detium/features/viewer/presentation/pdf_engine_provider.dart';
import 'package:detium/features/viewer/presentation/widgets/floating_toolbar.dart';

class _MemoryDrawingsRepository implements DrawingsRepository {
  List<DrawingStroke> strokes = [];

  @override
  Future<List<DrawingStroke>> loadAll() async => List.of(strokes);

  @override
  Future<void> saveAll(List<DrawingStroke> strokes) async {
    this.strokes = List.of(strokes);
  }
}

Future<({PdfEngine engine, DrawingController controller})> _pumpToolbar(
  WidgetTester tester, {
  bool isMobile = false,
  DrawingBarSide drawingBarSide = DrawingBarSide.left,
}) async {
  final engine = PdfEngine();
  addTearDown(engine.dispose);
  final controller = DrawingController(repository: _MemoryDrawingsRepository());
  addTearDown(controller.dispose);
  await controller.load();

  late Directory directory;
  late bool loaded;
  await tester.runAsync(() async {
    directory = await Directory.systemTemp.createTemp('detium-drawing-bar');
    final file = File('${directory.path}/livro.pdf');
    await file.writeAsBytes([1, 2, 3]);
    loaded = await engine.loadSelection(
      PdfSelectionSuccess(name: 'livro.pdf', path: file.path),
    );
  });
  addTearDown(() {
    if (directory.existsSync()) directory.deleteSync(recursive: true);
  });
  expect(loaded, isTrue);
  engine.onDocumentLoaded(1);

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: PdfEngineProvider(
          engine: engine,
          child: DrawingScope(
            controller: controller,
            child: FloatingToolbar(
              isMobile: isMobile,
              drawingBarSide: drawingBarSide,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();

  return (engine: engine, controller: controller);
}

void main() {
  testWidgets('botão de pintura ativa o desenho e abre a barra de pintura', (
    tester,
  ) async {
    final fixture = await _pumpToolbar(tester);

    expect(find.byKey(const ValueKey('drawing-bar-button')), findsNothing);
    expect(find.byKey(const ValueKey('drawing-bar')), findsNothing);
    expect(fixture.engine.tool, PdfTool.pan);

    await tester.tap(find.byKey(const ValueKey('drawing-button')));
    await tester.pump();

    expect(fixture.engine.tool, PdfTool.draw);
    expect(find.byKey(const ValueKey('drawing-bar')), findsOneWidget);
    expect(find.byKey(const ValueKey('drawing-bar-wrap')), findsOneWidget);
    expect(find.byKey(const ValueKey('drawing-bar-scroll')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('drawing-button')));
    await tester.pump();

    expect(fixture.engine.tool, PdfTool.pan);
    expect(find.byKey(const ValueKey('drawing-bar')), findsNothing);
  });

  testWidgets(
    'barra de pintura some ao trocar para mover ou selecionar texto',
    (tester) async {
      final fixture = await _pumpToolbar(tester);

      await tester.tap(find.byKey(const ValueKey('drawing-button')));
      await tester.pump();
      expect(fixture.engine.tool, PdfTool.draw);
      expect(find.byKey(const ValueKey('drawing-bar')), findsOneWidget);

      await tester.tap(find.byTooltip('Mover (arrastar página)'));
      await tester.pump();
      expect(fixture.engine.tool, PdfTool.pan);
      expect(find.byKey(const ValueKey('drawing-bar')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('drawing-button')));
      await tester.pump();
      expect(fixture.engine.tool, PdfTool.draw);
      expect(find.byKey(const ValueKey('drawing-bar')), findsOneWidget);

      await tester.tap(find.byTooltip('Selecionar texto'));
      await tester.pump();
      expect(fixture.engine.tool, PdfTool.selection);
      expect(find.byKey(const ValueKey('drawing-bar')), findsNothing);
    },
  );

  testWidgets(
    'no mobile a barra de pintura fica vertical, flutuante e com rolagem limitada',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fixture = await _pumpToolbar(tester, isMobile: true);
      await tester.tap(find.byKey(const ValueKey('drawing-button')));
      await tester.pump();

      final bar = find.byKey(const ValueKey('drawing-bar'));
      expect(bar, findsOneWidget);
      expect(find.byKey(const ValueKey('drawing-bar-wrap')), findsNothing);

      final scrollFinder = find.byKey(const ValueKey('drawing-bar-scroll'));
      expect(scrollFinder, findsOneWidget);
      expect(
        tester.widget<SingleChildScrollView>(scrollFinder).scrollDirection,
        Axis.vertical,
      );

      final barSize = tester.getSize(bar);
      expect(barSize.width, 56);
      expect(barSize.height, lessThanOrEqualTo(260));
      expect(tester.takeException(), isNull);

      final barRect = tester.getRect(bar);
      expect(barRect.left, 12);
      expect(barRect.center.dy, closeTo(844 / 2, 0.5));

      final scrollable = tester.state<ScrollableState>(
        find.descendant(of: scrollFinder, matching: find.byType(Scrollable)),
      );
      expect(scrollable.position.maxScrollExtent, greaterThan(0));
      final penMaxScrollExtent = scrollable.position.maxScrollExtent;
      await tester.drag(scrollFinder, const Offset(0, -80));
      await tester.pump();
      expect(scrollable.position.pixels, greaterThan(0));
      expect(tester.takeException(), isNull);

      scrollable.position.jumpTo(0);
      await tester.pump();

      await tester.tap(find.byTooltip('Borracha'));
      await tester.pump();

      expect(fixture.controller.tool, DrawingTool.eraser);
      expect(fixture.engine.tool, PdfTool.draw);
      expect(find.byKey(const ValueKey('eraser-size-slider')), findsOneWidget);
      expect(tester.getSize(bar), barSize);
      expect(scrollable.position.maxScrollExtent, penMaxScrollExtent);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'mantém o mesmo tamanho da barra ao alternar entre lápis e borracha',
    (tester) async {
      final fixture = await _pumpToolbar(tester);
      await tester.tap(find.byKey(const ValueKey('drawing-button')));
      await tester.pump();

      final bar = find.byKey(const ValueKey('drawing-bar'));
      final penSize = tester.getSize(bar);
      expect(find.byKey(const ValueKey('eraser-size-slider')), findsNothing);

      await tester.tap(find.byTooltip('Borracha'));
      await tester.pump();

      expect(fixture.controller.tool, DrawingTool.eraser);
      expect(find.byKey(const ValueKey('eraser-size-slider')), findsOneWidget);
      expect(tester.getSize(bar), penSize);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Lápis'));
      await tester.pump();

      expect(fixture.controller.tool, DrawingTool.pen);
      expect(find.byKey(const ValueKey('eraser-size-slider')), findsNothing);
      expect(tester.getSize(bar), penSize);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'no mobile a barra de pintura fica centralizada no lado direito quando configurada',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await _pumpToolbar(
        tester,
        isMobile: true,
        drawingBarSide: DrawingBarSide.right,
      );
      await tester.tap(find.byKey(const ValueKey('drawing-button')));
      await tester.pump();

      final bar = find.byKey(const ValueKey('drawing-bar'));
      expect(bar, findsOneWidget);
      final barRect = tester.getRect(bar);
      expect(barRect.right, 390 - 12);
      expect(barRect.center.dy, closeTo(844 / 2, 0.5));
      expect(tester.takeException(), isNull);
    },
  );
}
