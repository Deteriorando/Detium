import 'package:flutter_test/flutter_test.dart';

import 'package:detium/features/viewer/domain/performance/performance_metric.dart';

void main() {
  test('formatBytes usa B, KB, MB e GB', () {
    expect(formatBytes(0), '0 B');
    expect(formatBytes(512), '512 B');
    expect(formatBytes(1536), '1.5 KB');
    expect(formatBytes(5 * 1024 * 1024), '5.0 MB');
    expect(formatBytes(2 * 1024 * 1024 * 1024), '2.00 GB');
  });

  test('cada métrica tem rótulo e valor formatados', () {
    const fps = FpsMetric(enabled: true, fps: 59.6);
    expect(fps.label, 'FPS');
    expect(fps.value, '60');

    const noFps = FpsMetric(enabled: true, fps: 0);
    expect(noFps.value, '—');

    const pageLoad = PageLoadMetric(enabled: true, milliseconds: 120);
    expect(pageLoad.label, 'Carregamento de páginas');
    expect(pageLoad.value, '120 ms');

    const unknownPageLoad = PageLoadMetric(enabled: true, milliseconds: null);
    expect(unknownPageLoad.value, '—');

    const memory = MemoryMetric(enabled: true, bytes: 3 * 1024 * 1024);
    expect(memory.label, 'Memória RAM');
    expect(memory.value, '3.0 MB');

    const storage = StorageMetric(enabled: true, bytes: 2 * 1024 * 1024);
    expect(storage.label, 'Armazenamento do livro');
    expect(storage.value, '2.0 MB');

    const unknownStorage = StorageMetric(enabled: true, bytes: null);
    expect(unknownStorage.value, '—');
  });

  test('configuração compara intervalo e métricas habilitadas', () {
    const base = PerformanceMetricsConfig(
      enabled: true,
      refreshInterval: Duration(milliseconds: 500),
    );
    const same = PerformanceMetricsConfig(
      enabled: true,
      refreshInterval: Duration(milliseconds: 500),
    );
    const changed = PerformanceMetricsConfig(
      enabled: true,
      refreshInterval: Duration(milliseconds: 500),
      showMemory: false,
    );

    expect(base, same);
    expect(base.hashCode, same.hashCode);
    expect(base, isNot(changed));
    expect(base.hasAnyMetric, isTrue);
    expect(
      const PerformanceMetricsConfig(
        showFps: false,
        showPageLoad: false,
        showMemory: false,
        showStorage: false,
      ).hasAnyMetric,
      isFalse,
    );
  });
}
