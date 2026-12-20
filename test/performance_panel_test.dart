import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:detium/features/viewer/domain/pdf_engine.dart';
import 'package:detium/features/viewer/domain/pdf_selection.dart';
import 'package:detium/features/viewer/domain/performance/performance_metric.dart';
import 'package:detium/features/viewer/presentation/performance/performance_monitor.dart';
import 'package:detium/features/viewer/presentation/performance/performance_panel.dart';
import 'package:detium/features/viewer/presentation/viewer_page.dart';

void main() {
  testWidgets('painel exibe apenas as métricas ativadas', (tester) async {
    final metrics = ValueNotifier<List<PerformanceMetric>>(const [
      FpsMetric(enabled: true, fps: 60),
      PageLoadMetric(enabled: true, milliseconds: 120),
      MemoryMetric(enabled: true, bytes: 20 * 1024 * 1024),
      StorageMetric(enabled: false, bytes: 5 * 1024 * 1024),
    ]);
    addTearDown(metrics.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PerformancePanel(metrics: metrics)),
      ),
    );

    expect(find.byKey(const ValueKey('performance-overlay')), findsOneWidget);
    expect(find.text('Desempenho'), findsOneWidget);
    expect(find.text('FPS'), findsOneWidget);
    expect(find.text('60'), findsOneWidget);
    expect(find.text('Carregamento de páginas'), findsOneWidget);
    expect(find.text('120 ms'), findsOneWidget);
    expect(find.text('Memória RAM'), findsOneWidget);
    expect(find.text('20.0 MB'), findsOneWidget);
    expect(find.text('Armazenamento do livro'), findsNothing);

    metrics.value = const [
      FpsMetric(enabled: false, fps: 60),
      PageLoadMetric(enabled: false, milliseconds: 10),
    ];
    await tester.pump();
    expect(find.text('Nenhuma métrica ativada.'), findsOneWidget);
  });

  testWidgets('visualizador mostra o painel apenas com depuração ativa', (
    tester,
  ) async {
    final config = ValueNotifier(const PerformanceMetricsConfig(enabled: true));
    addTearDown(config.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: PdfViewerPage(
          initialSelection: const PdfSelectionSuccess(
            name: 'livro.pdf',
            path: '/caminho/que/nao/existe.pdf',
          ),
          performanceConfig: config,
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('performance-overlay')), findsOneWidget);

    config.value = const PerformanceMetricsConfig(enabled: false);
    await tester.pump();
    expect(find.byKey(const ValueKey('performance-overlay')), findsNothing);

    // Descarta a página antes do fim do teste para encerrar o timer.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('card de desempenho é arrastável e limitado pela AppBar', (
    tester,
  ) async {
    final metrics = ValueNotifier<List<PerformanceMetric>>(const [
      FpsMetric(enabled: true, fps: 60),
      MemoryMetric(enabled: true, bytes: 20 * 1024 * 1024),
    ]);
    addTearDown(metrics.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: const Text('Leitor')),
          body: PerformancePanel(metrics: metrics),
        ),
      ),
    );
    await tester.pump();

    final card = find.byKey(const ValueKey('performance-overlay'));
    final appBarBottom = tester.getBottomLeft(find.byType(AppBar)).dy;
    expect(tester.getTopLeft(card), Offset(8, appBarBottom + 8));

    // Arrasta para baixo/direita dentro da área livre.
    await tester.drag(card, const Offset(120, 90));
    await tester.pump();
    final moved = tester.getTopLeft(card);
    expect(moved.dx, greaterThan(8));
    expect(moved.dy, greaterThan(appBarBottom + 8));

    // Não ultrapassa as bordas inferior/direita da tela.
    await tester.drag(card, const Offset(2000, 2000));
    await tester.pump();
    final atBottomRight = tester.getRect(card);
    expect(atBottomRight.right, lessThanOrEqualTo(800.0));
    expect(atBottomRight.bottom, lessThanOrEqualTo(600.0));

    // Não sobe por cima da AppBar nem sai pela esquerda.
    await tester.drag(card, const Offset(-3000, -3000));
    await tester.pump();
    expect(tester.getTopLeft(card), Offset(0, appBarBottom));
  });

  testWidgets('área fora do card de desempenho continua chegando ao PDF', (
    tester,
  ) async {
    final metrics = ValueNotifier<List<PerformanceMetric>>(const [
      FpsMetric(enabled: true, fps: 60),
    ]);
    addTearDown(metrics.dispose);
    var backgroundTaps = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => backgroundTaps++,
                  child: const ColoredBox(color: Colors.white),
                ),
              ),
              Positioned.fill(child: PerformancePanel(metrics: metrics)),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tapAt(const Offset(700, 500));
    expect(backgroundTaps, 1);

    await tester.tap(find.byKey(const ValueKey('performance-overlay')));
    expect(backgroundTaps, 1);
  });

  testWidgets('card de desempenho respeita o painel de anotações à direita', (
    tester,
  ) async {
    final metrics = ValueNotifier<List<PerformanceMetric>>(const [
      FpsMetric(enabled: true, fps: 60),
    ]);
    addTearDown(metrics.dispose);

    Widget buildPanel({required bool annotationsOpen}) {
      return MaterialApp(
        home: Scaffold(
          body: PerformancePanel(
            metrics: metrics,
            rightInset: annotationsOpen ? 360 : 0,
          ),
        ),
      );
    }

    await tester.pumpWidget(buildPanel(annotationsOpen: false));
    await tester.pump();
    final card = find.byKey(const ValueKey('performance-overlay'));

    await tester.drag(card, const Offset(2000, 0));
    await tester.pump();
    expect(tester.getTopRight(card).dx, lessThanOrEqualTo(800.0));

    // Com anotações abertas, o card é trazido para a esquerda do painel.
    await tester.pumpWidget(buildPanel(annotationsOpen: true));
    await tester.pump();
    expect(tester.getTopRight(card).dx, lessThanOrEqualTo(440.0));

    // E não pode ser arrastado para dentro do painel.
    await tester.drag(card, const Offset(1000, 0));
    await tester.pump();
    expect(tester.getTopRight(card).dx, lessThanOrEqualTo(440.0));
  });

  testWidgets('visualizador limita o card de desempenho pela aba de anotações', (
    tester,
  ) async {
    final config = ValueNotifier(const PerformanceMetricsConfig(enabled: true));
    addTearDown(config.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: PdfViewerPage(
          initialSelection: const PdfSelectionSuccess(
            name: 'livro.pdf',
            path: '/caminho/que/nao/existe.pdf',
          ),
          performanceConfig: config,
          openAnnotationsOnStart: true,
          annotationsPanelBuilder: (context, documentPath, onGoToPage) {
            return const SizedBox.expand(
              key: ValueKey('test-annotations-content'),
            );
          },
        ),
      ),
    );
    await tester.pump();

    final annotations = find.byKey(
      const ValueKey('test-annotations-content'),
    );
    expect(annotations, findsOneWidget);
    final annotationsLeft = tester.getTopLeft(annotations).dx;
    final card = find.byKey(const ValueKey('performance-overlay'));

    await tester.drag(card, const Offset(2000, 0));
    await tester.pump();
    expect(tester.getTopRight(card).dx, lessThanOrEqualTo(annotationsLeft));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  test('PerformanceMonitor coleta as quatro métricas configuradas', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final engine = PdfEngine();
    final monitor = PerformanceMonitor(
      engine: engine,
      config: const PerformanceMetricsConfig(
        enabled: true,
        refreshInterval: Duration(milliseconds: 500),
      ),
    );

    await monitor.refreshNow();

    expect(monitor.value, hasLength(4));
    expect(monitor.value.whereType<FpsMetric>().single.enabled, isTrue);
    expect(monitor.value.whereType<PageLoadMetric>().single.enabled, isTrue);
    expect(monitor.value.whereType<MemoryMetric>().single.enabled, isTrue);
    expect(monitor.value.whereType<StorageMetric>().single.enabled, isTrue);
    expect(
      monitor.value.whereType<MemoryMetric>().single.bytes,
      greaterThan(0),
    );
    expect(monitor.value.whereType<StorageMetric>().single.bytes, isNull);

    monitor.dispose();
    engine.dispose();
  });
}
