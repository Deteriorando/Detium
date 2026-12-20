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
