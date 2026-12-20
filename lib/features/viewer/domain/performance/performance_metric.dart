/// Formata uma quantidade de bytes para exibição compacta.
String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  final kilobytes = bytes / 1024;
  if (kilobytes < 1024) return '${kilobytes.toStringAsFixed(1)} KB';
  final megabytes = kilobytes / 1024;
  if (megabytes < 1024) return '${megabytes.toStringAsFixed(1)} MB';
  return '${(megabytes / 1024).toStringAsFixed(2)} GB';
}

/// Configuração do painel de desempenho do visualizador.
class PerformanceMetricsConfig {
  const PerformanceMetricsConfig({
    this.enabled = false,
    this.refreshInterval = const Duration(seconds: 1),
    this.showFps = true,
    this.showPageLoad = true,
    this.showMemory = true,
    this.showStorage = true,
  });

  /// Ativa o painel no visualizador.
  final bool enabled;

  /// Intervalo entre atualizações.
  final Duration refreshInterval;

  /// Métricas exibidas individualmente.
  final bool showFps;
  final bool showPageLoad;
  final bool showMemory;
  final bool showStorage;

  /// True quando pelo menos uma métrica está habilitada.
  bool get hasAnyMetric => showFps || showPageLoad || showMemory || showStorage;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is PerformanceMetricsConfig &&
            other.enabled == enabled &&
            other.refreshInterval == refreshInterval &&
            other.showFps == showFps &&
            other.showPageLoad == showPageLoad &&
            other.showMemory == showMemory &&
            other.showStorage == showStorage;
  }

  @override
  int get hashCode => Object.hash(
    enabled,
    refreshInterval,
    showFps,
    showPageLoad,
    showMemory,
    showStorage,
  );
}

/// Informação exibida no painel de desempenho.
///
/// Cada métrica é uma classe própria e carrega sua flag [enabled], permitindo
/// ligar/desligar cada linha individualmente.
sealed class PerformanceMetric {
  const PerformanceMetric({required this.enabled});

  final bool enabled;

  /// Rótulo exibido no painel.
  String get label;

  /// Valor já formatado para exibição.
  String get value;
}

/// Quadros por segundo estimados pelo tempo médio de renderização.
class FpsMetric extends PerformanceMetric {
  const FpsMetric({required super.enabled, required this.fps});

  final double fps;

  @override
  String get label => 'FPS';

  @override
  String get value => fps > 0 ? fps.round().toString() : '—';
}

/// Tempo entre a troca de página e a página visível ficar pronta.
class PageLoadMetric extends PerformanceMetric {
  const PageLoadMetric({required super.enabled, required this.milliseconds});

  final int? milliseconds;

  @override
  String get label => 'Carregamento de páginas';

  @override
  String get value => milliseconds == null ? '—' : '$milliseconds ms';
}

/// Memória residente usada pelo processo do app.
class MemoryMetric extends PerformanceMetric {
  const MemoryMetric({required super.enabled, required this.bytes});

  final int bytes;

  @override
  String get label => 'Memória RAM';

  @override
  String get value => formatBytes(bytes);
}

/// Tamanho do arquivo PDF aberto.
class StorageMetric extends PerformanceMetric {
  const StorageMetric({required super.enabled, required this.bytes});

  final int? bytes;

  @override
  String get label => 'Armazenamento do livro';

  @override
  String get value => bytes == null ? '—' : formatBytes(bytes!);
}
