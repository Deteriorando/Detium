import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/overlay_opacity.dart';
import '../performance/performance_monitor.dart';
import '../performance/performance_panel.dart';

class ViewerPerformanceOverlay extends StatelessWidget {
  const ViewerPerformanceOverlay({
    super.key,
    required this.metrics,
    required this.isAnnotationsOpen,
    required this.hasAnnotationsPanel,
    required this.overlayOpacity,
    required this.annotationsPanelWidth,
  });

  final PerformanceMonitor metrics;
  final ValueListenable<bool> isAnnotationsOpen;
  final bool hasAnnotationsPanel;
  final ValueListenable<ViewerOverlayOpacity> overlayOpacity;
  final double annotationsPanelWidth;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ValueListenableBuilder<bool>(
        valueListenable: isAnnotationsOpen,
        builder: (context, annotationsOpen, _) {
          final panelVisible = annotationsOpen && hasAnnotationsPanel;

          return ValueListenableBuilder<ViewerOverlayOpacity>(
            valueListenable: overlayOpacity,
            builder: (context, opacity, _) {
              return PerformancePanel(
                metrics: metrics,
                rightInset: panelVisible ? annotationsPanelWidth : 0,
                opacity: opacity.performancePanel,
              );
            },
          );
        },
      ),
    );
  }
}
