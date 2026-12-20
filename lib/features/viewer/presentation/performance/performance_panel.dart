import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../domain/performance/performance_metric.dart';

/// Painel flutuante com as métricas de desempenho do visualizador.
///
/// Fica sobre a página, logo abaixo da AppBar, e não intercepta cliques no PDF.
class PerformancePanel extends StatelessWidget {
  const PerformancePanel({super.key, required this.metrics});

  final ValueListenable<List<PerformanceMetric>> metrics;

  IconData _iconFor(PerformanceMetric metric) {
    return switch (metric) {
      FpsMetric() => Icons.speed,
      PageLoadMetric() => Icons.hourglass_bottom,
      MemoryMetric() => Icons.memory,
      StorageMetric() => Icons.storage,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return IgnorePointer(
      child: ValueListenableBuilder<List<PerformanceMetric>>(
        valueListenable: metrics,
        builder: (context, allMetrics, _) {
          final visible = [
            for (final metric in allMetrics)
              if (metric.enabled) metric,
          ];
          return Container(
            key: const ValueKey('performance-overlay'),
            constraints: const BoxConstraints(maxWidth: 260),
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: BoxDecoration(
              color: colorScheme.surface.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colorScheme.outlineVariant),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.monitor_heart_outlined,
                      size: 16,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Desempenho',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (visible.isEmpty)
                  Text(
                    'Nenhuma métrica ativada.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  )
                else
                  for (final metric in visible)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Icon(
                            _iconFor(metric),
                            size: 15,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              metric.label,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            metric.value,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}
