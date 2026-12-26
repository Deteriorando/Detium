import 'package:material_ui/material_ui.dart';

import '../../domain/overlay_appearance.dart';
import '../../domain/pdf_engine.dart';
import '../../../drawing/domain/drawing_bar_side.dart';
import 'floating_toolbar.dart';

/// Mostra a barra flutuante somente quando há documento aberto.
class ToolbarOverlay extends StatelessWidget {
  final PdfEngine engine;
  final double opacity;
  final double blur;
  final bool isMobile;
  final DrawingBarSide drawingBarSide;

  const ToolbarOverlay({
    super.key,
    required this.engine,
    this.opacity = ViewerOverlayAppearance.defaultToolbarOpacity,
    this.blur = ViewerOverlayAppearance.defaultToolbarBlur,
    this.isMobile = false,
    this.drawingBarSide = DrawingBarSide.left,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: engine,
      builder: (context, _) {
        if (!engine.hasDocument) return const SizedBox.shrink();
        final toolbar = FloatingToolbar(
          opacity: opacity,
          blur: blur,
          isMobile: isMobile,
          drawingBarSide: drawingBarSide,
        );
        return RepaintBoundary(
          child: isMobile
              ? toolbar
              : Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    child: toolbar,
                  ),
                ),
        );
      },
    );
  }
}
