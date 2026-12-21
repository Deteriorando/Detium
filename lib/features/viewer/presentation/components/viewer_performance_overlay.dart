import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/overlay_appearance.dart';
import '../performance/performance_monitor.dart';
import '../performance/performance_panel.dart';

class ViewerPerformanceOverlay extends StatelessWidget {
  const ViewerPerformanceOverlay({
    super.key,
    required this.metrics,
    required this.isAnnotationsOpen,
    required this.hasAnnotationsPanel,
    required this.overlayAppearance,
    required this.annotationsPanelWidth,
  });

  final PerformanceMonitor metrics;
  final ValueListenable<bool> isAnnotationsOpen;
  final bool hasAnnotationsPanel;
  final ValueListenable<ViewerOverlayAppearance> overlayAppearance;
  final double annotationsPanelWidth;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ValueListenableBuilder<bool>(
        valueListenable: isAnnotationsOpen,
        builder: (context, annotationsOpen, _) {
          final panelVisible = annotationsOpen && hasAnnotationsPanel;

          return ValueListenableBuilder<ViewerOverlayAppearance>(
            valueListenable: overlayAppearance,
            builder: (context, appearance, _) {
              return PerformancePanel(
                metrics: metrics,
                rightInset: panelVisible ? annotationsPanelWidth : 0,
                opacity: appearance.performancePanelOpacity,
                blur: appearance.performancePanelBlur,
              );
            },
          );
        },
      ),
    );
  }
}
