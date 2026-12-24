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
    this.isMarkingsOpen,
  });

  final PerformanceMonitor metrics;
  final ValueListenable<bool> isAnnotationsOpen;
  final ValueListenable<bool>? isMarkingsOpen;
  final bool hasAnnotationsPanel;
  final ValueListenable<ViewerOverlayAppearance> overlayAppearance;
  final double annotationsPanelWidth;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ListenableBuilder(
        listenable: Listenable.merge([isAnnotationsOpen, isMarkingsOpen]),
        builder: (context, _) {
          // As duas categorias ocupam o mesmo lugar na lateral.
          final panelVisible =
              (isAnnotationsOpen.value && hasAnnotationsPanel) ||
              (isMarkingsOpen?.value ?? false);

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
