import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../domain/overlay_appearance.dart';
import '../../domain/performance/performance_metric.dart';
import '../widgets/overlay_blur.dart';

/// Painel flutuante com as métricas de desempenho do visualizador.
///
/// O card pode ser arrastado pela tela e fica limitado à área disponível
/// abaixo da AppBar e à esquerda do painel de anotações ([rightInset]). Fora
/// do card, os cliques continuam chegando ao PDF.
class PerformancePanel extends StatefulWidget {
  const PerformancePanel({
    super.key,
    required this.metrics,
    this.rightInset = 0,
    this.opacity = ViewerOverlayAppearance.defaultPerformancePanelOpacity,
    this.blur = ViewerOverlayAppearance.defaultPerformancePanelBlur,
  });

  final ValueListenable<List<PerformanceMetric>> metrics;

  /// Largura ocupada por painéis sobrepostos à direita (ex.: anotações).
  final double rightInset;

  /// Opacidade do fundo do card (0.0 a 1.0).
  final double opacity;

  /// Desfoque de fundo do card, em pixels.
  final double blur;

  @override
  State<PerformancePanel> createState() => _PerformancePanelState();
}

class _PerformancePanelState extends State<PerformancePanel> {
  static const double _edgeInset = 8;

  final GlobalKey _cardKey = GlobalKey();
  Offset _offset = const Offset(_edgeInset, _edgeInset);
  Size _availableSize = Size.zero;

  Size? _measureCard() {
    final renderObject = _cardKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return null;
    return renderObject.size;
  }

  Offset _clampOffset(Offset offset, Size available, Size card) {
    final maxLeft = math.max(0.0, available.width - card.width);
    final maxTop = math.max(0.0, available.height - card.height);
    return Offset(
      offset.dx.clamp(0.0, maxLeft).toDouble(),
      offset.dy.clamp(0.0, maxTop).toDouble(),
    );
  }

  void _clampAfterLayout() {
    if (!mounted) return;
    final card = _measureCard();
    if (card == null) return;
    final next = _clampOffset(_offset, _availableSize, card);
    if (next == _offset) return;
    setState(() => _offset = next);
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final card = _measureCard();
    if (card == null) return;
    final next = _clampOffset(_offset + details.delta, _availableSize, card);
    if (next == _offset) return;
    setState(() => _offset = next);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = Size(
          math.max(0.0, constraints.maxWidth - widget.rightInset),
          constraints.maxHeight,
        );
        _availableSize = available;
        final cardSize = _measureCard();
        final effective = cardSize == null
            ? Offset(
                _offset.dx.clamp(0.0, available.width).toDouble(),
                _offset.dy.clamp(0.0, available.height).toDouble(),
              )
            : _clampOffset(_offset, available, cardSize);
        _offset = effective;
        // Se o card mudar de altura (métricas ativadas) ou a área disponível
        // mudar (painel de anotações), reajusta a posição após o layout.
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _clampAfterLayout(),
        );
        return Stack(
          children: [
            Positioned(
              left: effective.dx,
              top: effective.dy,
              child: SizedBox(
                key: _cardKey,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanUpdate: _onPanUpdate,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.move,
                    child: ValueListenableBuilder<List<PerformanceMetric>>(
                      valueListenable: widget.metrics,
                      builder: (context, allMetrics, _) {
                        final theme = Theme.of(context);
                        final colorScheme = theme.colorScheme;
                        final visible = [
                          for (final metric in allMetrics)
                            if (metric.enabled) metric,
                        ];
                        return Container(
                          key: const ValueKey('performance-overlay'),
                          constraints: const BoxConstraints(maxWidth: 260),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black26,
                                blurRadius: 12,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: OverlayBlur(
                            blur: widget.blur,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(
                                12,
                                10,
                                12,
                                10,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.surface.withValues(
                                  alpha: widget.opacity,
                                ),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: colorScheme.outlineVariant,
                                ),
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
                                      Expanded(
                                        child: Text(
                                          'Desempenho',
                                          style: theme.textTheme.labelLarge
                                              ?.copyWith(
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                      ),
                                      Icon(
                                        Icons.drag_indicator,
                                        size: 16,
                                        color: colorScheme.outline,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  if (visible.isEmpty)
                                    Text(
                                      'Nenhuma métrica ativada.',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                    )
                                  else
                                    for (final metric in visible)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 3,
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              _iconFor(metric),
                                              size: 15,
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                metric.label,
                                                style:
                                                    theme.textTheme.bodySmall,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              metric.value,
                                              style: theme.textTheme.labelMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  IconData _iconFor(PerformanceMetric metric) {
    return switch (metric) {
      FpsMetric() => Icons.speed,
      PageLoadMetric() => Icons.hourglass_bottom,
      MemoryMetric() => Icons.memory,
      StorageMetric() => Icons.storage,
    };
  }
}
