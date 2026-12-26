import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/platform/app_platform.dart';
import '../../../../core/widgets/blocking_wait_overlay.dart';
import '../../../../core/widgets/waiting_messages.dart';
import '../../../../mobile/annotations/mobile_annotations_overlay.dart';
import '../../../drawing/domain/drawing_bar_side.dart';
import '../../../drawing/domain/drawing_controller.dart';
import '../../../drawing/presentation/drawing_scope.dart';
import '../../../markings/domain/marking_overlay.dart';
import '../../domain/overlay_appearance.dart';
import '../../domain/pdf_engine.dart';
import '../../domain/pdf_navigation_target.dart';
import '../../domain/selection/selection_markup.dart';
import '../../domain/selection_handle_shape.dart';
import '../input/keyboard_zoom.dart';
import '../pdf_engine_provider.dart';
import '../performance/performance_monitor.dart';
import '../render/pdf_render_view.dart';
import '../selection/pdf_selection_controller.dart';
import 'annotations_overlay.dart';
import 'markings_management_overlay.dart';
import 'panel_category_bar.dart';
import 'toolbar_overlay.dart';
import 'viewer_app_bar.dart';
import 'viewer_performance_overlay.dart';

/// Árvore visual do leitor: AppBar, PDF, toolbar e camadas de anotações.
class ViewerPageContent extends StatelessWidget {
  const ViewerPageContent({
    super.key,
    required this.engine,
    required this.selectionController,
    required this.isSelectingPdf,
    required this.annotationsOpen,
    this.markingsOpen,
    this.markingsManagementPanelBuilder,
    required this.performanceMonitor,
    required this.overlayAppearance,
    required this.annotationsPanelBuilder,
    required this.onToggleAnnotations,
    required this.onCloseAnnotations,
    this.onShowAnnotations,
    this.onShowMarkings,
    this.onCloseMarkings,
    required this.onNavigate,
    required this.onSelectPdf,
    required this.onAnnotateSelection,
    required this.onFreeMarking,
    this.onConventionalMarking,
    this.chooseColorBeforeMarking,
    required this.markingsListenable,
    required this.markingsOverlayBuilder,
    required this.mouseScrollAmount,
    required this.contextMenuFollowsPdf,
    required this.onOpenSettings,
    this.selectionHandleShape,
    this.drawingBarSide,
    this.drawingController,
  });

  static const double _annotationsPanelWidth = 360;

  final PdfEngine engine;
  final PdfSelectionController selectionController;
  final bool isSelectingPdf;
  final ValueNotifier<bool> annotationsOpen;
  final ValueNotifier<bool>? markingsOpen;
  final MarkingsManagementPanelBuilder? markingsManagementPanelBuilder;
  final PerformanceMonitor? performanceMonitor;
  final ValueListenable<ViewerOverlayAppearance>? overlayAppearance;
  final AnnotationsPanelBuilder? annotationsPanelBuilder;
  final VoidCallback onToggleAnnotations;
  final VoidCallback onCloseAnnotations;
  /// Troca a categoria do painel aberto.
  final VoidCallback? onShowAnnotations;
  final VoidCallback? onShowMarkings;
  final VoidCallback? onCloseMarkings;
  final PdfNavigationCallback onNavigate;
  final VoidCallback onSelectPdf;
  final Future<void> Function(SelectionMarkup selection)? onAnnotateSelection;
  final CreateMarkingCallback? onFreeMarking;
  final CreateConventionalMarkingCallback? onConventionalMarking;
  final ValueListenable<bool>? chooseColorBeforeMarking;
  final Listenable? markingsListenable;
  final MarkingOverlayBuilder? markingsOverlayBuilder;
  final ValueListenable<double>? mouseScrollAmount;
  final ValueListenable<bool>? contextMenuFollowsPdf;
  final ValueListenable<PdfSelectionHandleShape>? selectionHandleShape;
  final ValueListenable<DrawingBarSide>? drawingBarSide;
  final VoidCallback? onOpenSettings;
  final DrawingController? drawingController;

  String? _currentDocumentId() => engine.pdfFile?.path;

  /// Une anotações e marcações em um só painel quando as duas existem.
  Widget _withPanelCategories(Widget child) {
    final showAnnotations = onShowAnnotations;
    final showMarkings = onShowMarkings;
    if (annotationsPanelBuilder == null ||
        markingsManagementPanelBuilder == null ||
        markingsOpen == null ||
        showAnnotations == null ||
        showMarkings == null) {
      return child;
    }
    return PanelCategoryScope(
      onSelect: (category) {
        if (category == PanelCategory.annotations) {
          showAnnotations();
        } else {
          showMarkings();
        }
      },
      child: child,
    );
  }

  Widget _withDrawing(Widget child) {
    final controller = drawingController;
    if (controller == null) return child;
    return DrawingScope(controller: controller, child: child);
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = isMobilePlatform;
    final resolvedOverlayAppearance =
        overlayAppearance ??
        const AlwaysStoppedAnimation(ViewerOverlayAppearance());
    final resolvedDrawingBarSide =
        drawingBarSide ?? const AlwaysStoppedAnimation(DrawingBarSide.left);
    return PdfEngineProvider(
      engine: engine,
      child: PopScope(
        canPop: !isSelectingPdf,
        child: Stack(
          children: [
            ExcludeFocus(
              excluding: isSelectingPdf,
              child: AbsorbPointer(
                absorbing: isSelectingPdf,
                child: Focus(
                  canRequestFocus: false,
                  skipTraversal: true,
                  onKeyEvent: (node, event) {
                    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
                      return KeyEventResult.ignored;
                    }
                    return handleZoomShortcut(engine, event.logicalKey)
                        ? KeyEventResult.handled
                        : KeyEventResult.ignored;
                  },
                  child: Scaffold(
                    appBar: ViewerAppBar(
                      engine: engine,
                      annotationsOpen: annotationsOpen,
                      markingsOpen: markingsOpen,
                      onToggleAnnotations: onToggleAnnotations,
                      onOpenSettings: onOpenSettings,
                    ),
                    body: SafeArea(
                      top: false,
                      child: _withDrawing(_withPanelCategories(Stack(
                        children: [
                          Positioned.fill(
                            child: RepaintBoundary(
                              child: PdfRenderView(
                                engine: engine,
                                onSelectPdf: onSelectPdf,
                                selectionController: selectionController,
                                onAnnotateSelection: onAnnotateSelection,
                                onFreeMarking: onFreeMarking,
                                onConventionalMarking: onConventionalMarking,
                                chooseColorBeforeMarking: chooseColorBeforeMarking,
                                markingsListenable: markingsListenable,
                                markingsOverlayBuilder: markingsOverlayBuilder,
                                mouseScrollAmount: mouseScrollAmount,
                                contextMenuFollowsPdf: contextMenuFollowsPdf,
                                overlayAppearance: overlayAppearance,
                                selectionHandleShape: selectionHandleShape,
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child:
                                ValueListenableBuilder<ViewerOverlayAppearance>(
                                  valueListenable: resolvedOverlayAppearance,
                                  builder: (context, appearance, _) =>
                                      ValueListenableBuilder<DrawingBarSide>(
                                        valueListenable: resolvedDrawingBarSide,
                                        builder: (context, side, _) =>
                                            ToolbarOverlay(
                                              engine: engine,
                                              opacity: appearance.toolbarOpacity,
                                              blur: appearance.toolbarBlur,
                                              isMobile: isMobile,
                                              drawingBarSide: side,
                                            ),
                                      ),
                                ),
                          ),
                          if (markingsOpen != null &&
                              markingsManagementPanelBuilder != null)
                            MarkingsManagementOverlay(
                              engine: engine,
                              isOpen: markingsOpen!,
                              panelBuilder: markingsManagementPanelBuilder,
                              documentPath: _currentDocumentId,
                              onClose: onCloseMarkings ?? () {},
                              width: _annotationsPanelWidth,
                              onNavigate: onNavigate,
                            ),
                          if (performanceMonitor != null)
                            ViewerPerformanceOverlay(
                              metrics: performanceMonitor!,
                              isAnnotationsOpen: annotationsOpen,
                              isMarkingsOpen: markingsOpen,
                              hasAnnotationsPanel:
                                  annotationsPanelBuilder != null,
                              overlayAppearance: resolvedOverlayAppearance,
                              annotationsPanelWidth: isMobile
                                  ? 0
                                  : _annotationsPanelWidth,
                            ),
                          if (isMobile)
                            MobileAnnotationsOverlay(
                              engine: engine,
                              isOpen: annotationsOpen,
                              panelBuilder: annotationsPanelBuilder,
                              documentPath: _currentDocumentId,
                              onNavigate: onNavigate,
                              onClose: onCloseAnnotations,
                            )
                          else
                            AnnotationsOverlay(
                              engine: engine,
                              isOpen: annotationsOpen,
                              panelBuilder: annotationsPanelBuilder,
                              documentPath: _currentDocumentId,
                              onNavigate: onNavigate,
                              width: _annotationsPanelWidth,
                            ),
                        ],
                      ))),
                    ),
                  ),
                ),
              ),
            ),
            if (isSelectingPdf)
              const Positioned.fill(
                child: BlockingWaitOverlay(message: waitingPdfSelectionMessage),
              ),
          ],
        ),
      ),
      // AppBar e barra flutuante escutam a engine separadamente (ver widgets)
      // para que notificações de página/zoom não reconstruam o viewer.
    );
  }
}
