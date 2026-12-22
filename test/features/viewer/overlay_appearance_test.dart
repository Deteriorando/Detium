import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:detium/features/annotations/data/in_memory_annotations_repository.dart';
import 'package:detium/features/annotations/domain/annotations_controller.dart';
import 'package:detium/features/annotations/presentation/widgets/annotations_panel.dart';
import 'package:detium/features/viewer/domain/pdf_engine.dart';
import 'package:detium/features/viewer/domain/performance/performance_metric.dart';
import 'package:detium/features/viewer/presentation/pdf_engine_provider.dart';
import 'package:detium/features/viewer/presentation/performance/performance_panel.dart';
import 'package:detium/features/viewer/presentation/widgets/floating_toolbar.dart';
import 'package:detium/features/viewer/presentation/widgets/overlay_blur.dart';

void main() {
  testWidgets('OverlayBlur só cria BackdropFilter quando há desfoque', (
    tester,
  ) async {
    const target = SizedBox(key: ValueKey('alvo'));

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: OverlayBlur(blur: 0, child: target)),
      ),
    );
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.byKey(const ValueKey('alvo')), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: OverlayBlur(
            blur: 12,
            borderRadius: BorderRadius.all(Radius.circular(8)),
            child: target,
          ),
        ),
      ),
    );
    expect(find.byType(BackdropFilter), findsOneWidget);
    final clip = tester.widget<ClipRRect>(find.byType(ClipRRect));
    expect(clip.borderRadius, const BorderRadius.all(Radius.circular(8)));
    expect(find.byType(ClipRect), findsNothing);

    // Sem arredondamento, o desfoque também não pode vazar do componente.
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: OverlayBlur(blur: 12, child: target),
        ),
      ),
    );
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.byType(ClipRect), findsOneWidget);
    expect(find.byType(ClipRRect), findsNothing);
  });

  testWidgets('barra flutuante aplica o desfoque configurável', (tester) async {
    final engine = PdfEngine();
    addTearDown(engine.dispose);

    Widget build(double blur) {
      return MaterialApp(
        home: Scaffold(
          body: PdfEngineProvider(
            engine: engine,
            child: FloatingToolbar(blur: blur),
          ),
        ),
      );
    }

    await tester.pumpWidget(build(0));
    expect(find.byType(BackdropFilter), findsNothing);

    await tester.pumpWidget(build(16));
    expect(find.byType(BackdropFilter), findsOneWidget);
  });

  testWidgets('painel de desempenho aplica o desfoque configurável', (
    tester,
  ) async {
    final metrics = ValueNotifier<List<PerformanceMetric>>(const [
      FpsMetric(enabled: true, fps: 60),
    ]);
    addTearDown(metrics.dispose);

    Widget build(double blur) {
      return MaterialApp(
        home: Scaffold(
          body: PerformancePanel(metrics: metrics, blur: blur),
        ),
      );
    }

    final card = find.byKey(const ValueKey('performance-overlay'));
    final blurFilter = find.descendant(
      of: card,
      matching: find.byType(BackdropFilter),
    );

    await tester.pumpWidget(build(0));
    expect(blurFilter, findsNothing);

    await tester.pumpWidget(build(10));
    expect(blurFilter, findsOneWidget);
  });

  testWidgets('painel de anotações aplica o desfoque configurável', (
    tester,
  ) async {
    final controller = AnnotationsController(
      repository: InMemoryAnnotationsRepository(),
    );
    addTearDown(controller.dispose);
    await controller.load();

    Widget build(double blur) {
      return MaterialApp(
        home: Scaffold(
          body: AnnotationsPanel(
            controller: controller,
            documentPath: null,
            onOpenAnnotation: (_) {},
            blur: blur,
          ),
        ),
      );
    }

    final panel = find.byKey(const ValueKey('annotations-panel'));
    final blurFilter = find.descendant(
      of: panel,
      matching: find.byType(BackdropFilter),
    );

    await tester.pumpWidget(build(0));
    expect(blurFilter, findsNothing);

    await tester.pumpWidget(build(8));
    expect(blurFilter, findsOneWidget);
  });
}
