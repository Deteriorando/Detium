import 'package:flutter/foundation.dart' show ValueNotifier;

import '../../core/platform/app_platform.dart';
import '../../features/drawing/domain/drawing_bar_side.dart';
import '../../features/settings/domain/app_settings.dart';
import '../../features/settings/domain/settings_controller.dart';
import '../../features/viewer/domain/overlay_appearance.dart';
import '../../features/viewer/domain/performance/performance_metric.dart';
import '../../features/viewer/domain/selection_behavior.dart';
import '../../features/viewer/domain/selection_handle_shape.dart';

/// Projeta [AppSettings] nos notificadores observados pelo visualizador.
///
/// Mantém num único lugar o mapeamento entre preferências persistidas e os
/// tipos de domínio do leitor, sincronizando-os automaticamente a cada
/// alteração das configurações.
class ViewerSettingsBindings {
  ViewerSettingsBindings(this.settingsController, {bool? isMobile})
    : _isMobile = isMobile ?? isMobilePlatform {
    final settings = settingsController.settings;
    performanceConfig = ValueNotifier(performanceConfigFrom(settings));
    mouseScrollAmount = ValueNotifier(settings.viewerMouseScrollAmount);
    contextMenuFollowsPdf = ValueNotifier(contextMenuFollowsPdfFrom(settings));
    chooseColorBeforeMarking = ValueNotifier(
      settings.viewerChooseColorBeforeMarking,
    );
    overlayAppearance = ValueNotifier(overlayAppearanceFrom(settings));
    selectionBehavior = ValueNotifier(
      selectionBehaviorFrom(settings, isMobile: _isMobile),
    );
    drawingBarSide = ValueNotifier(drawingBarSideFrom(settings));
    settingsController.addListener(_syncAll);
  }

  final SettingsController settingsController;
  final bool _isMobile;

  late final ValueNotifier<PerformanceMetricsConfig> performanceConfig;
  late final ValueNotifier<double> mouseScrollAmount;
  late final ValueNotifier<bool> contextMenuFollowsPdf;
  late final ValueNotifier<bool> chooseColorBeforeMarking;
  late final ValueNotifier<ViewerOverlayAppearance> overlayAppearance;
  late final ValueNotifier<PdfSelectionBehavior> selectionBehavior;
  late final ValueNotifier<DrawingBarSide> drawingBarSide;

  void _syncAll() {
    final settings = settingsController.settings;
    _update(performanceConfig, performanceConfigFrom(settings));
    _update(mouseScrollAmount, settings.viewerMouseScrollAmount);
    _update(contextMenuFollowsPdf, contextMenuFollowsPdfFrom(settings));
    _update(
      chooseColorBeforeMarking,
      settings.viewerChooseColorBeforeMarking,
    );
    _update(overlayAppearance, overlayAppearanceFrom(settings));
    _update(
      selectionBehavior,
      selectionBehaviorFrom(settings, isMobile: _isMobile),
    );
    _update(drawingBarSide, drawingBarSideFrom(settings));
  }

  static void _update<T>(ValueNotifier<T> notifier, T next) {
    if (next == notifier.value) return;
    notifier.value = next;
  }

  void dispose() {
    settingsController.removeListener(_syncAll);
    performanceConfig.dispose();
    mouseScrollAmount.dispose();
    contextMenuFollowsPdf.dispose();
    chooseColorBeforeMarking.dispose();
    overlayAppearance.dispose();
    selectionBehavior.dispose();
    drawingBarSide.dispose();
  }
}

PerformanceMetricsConfig performanceConfigFrom(AppSettings settings) {
  return PerformanceMetricsConfig(
    enabled: settings.debugEnabled,
    refreshInterval: Duration(milliseconds: settings.debugRefreshIntervalMs),
    showFps: settings.debugShowFps,
    showPageLoad: settings.debugShowPageLoad,
    showMemory: settings.debugShowMemory,
    showStorage: settings.debugShowStorage,
  );
}

bool contextMenuFollowsPdfFrom(AppSettings settings) {
  return settings.viewerContextMenuPosition ==
      ViewerContextMenuPosition.followsPdf;
}

ViewerOverlayAppearance overlayAppearanceFrom(AppSettings settings) {
  return ViewerOverlayAppearance(
    toolbarOpacity: settings.opacityOf(TransparentComponent.floatingToolbar),
    toolbarBlur: settings.blurOf(TransparentComponent.floatingToolbar),
    performancePanelOpacity: settings.opacityOf(
      TransparentComponent.performancePanel,
    ),
    performancePanelBlur: settings.blurOf(TransparentComponent.performancePanel),
    selectionMenuOpacity: settings.opacityOf(TransparentComponent.selectionMenu),
    selectionMenuBlur: settings.blurOf(TransparentComponent.selectionMenu),
  );
}

PdfSelectionBehavior selectionBehaviorFrom(
  AppSettings settings, {
  required bool isMobile,
}) {
  final handleShape = switch (settings.selectionHandleShape) {
    SelectionHandleShape.circular => PdfSelectionHandleShape.circular,
    SelectionHandleShape.triangular => PdfSelectionHandleShape.triangular,
    SelectionHandleShape.square => PdfSelectionHandleShape.square,
  };
  return PdfSelectionBehavior.resolve(
    advancedSelection: settings.viewerAdvancedSelection,
    forceAdvanced: isMobile,
    handleShape: handleShape,
  );
}

DrawingBarSide drawingBarSideFrom(AppSettings settings) {
  return switch (settings.viewerDrawingBarSide) {
    ViewerDrawingBarSide.left => DrawingBarSide.left,
    ViewerDrawingBarSide.right => DrawingBarSide.right,
  };
}
