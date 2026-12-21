import 'package:material_ui/material_ui.dart';

import '../../domain/overlay_appearance.dart';
import '../../domain/pdf_engine.dart';
import 'floating_toolbar.dart';

/// Mostra a barra flutuante somente quando há documento aberto.
class ToolbarOverlay extends StatelessWidget {
  final PdfEngine engine;
  final VoidCallback? onMarkSelection;
  final double opacity;
  final double blur;

  const ToolbarOverlay({
    super.key,
    required this.engine,
    this.onMarkSelection,
    this.opacity = ViewerOverlayAppearance.defaultToolbarOpacity,
    this.blur = ViewerOverlayAppearance.defaultToolbarBlur,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: engine,
      builder: (context, _) {
        if (!engine.hasDocument) return const SizedBox.shrink();
        return RepaintBoundary(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: FloatingToolbar(
                onMarkSelection: onMarkSelection,
                opacity: opacity,
                blur: blur,
              ),
            ),
          ),
        );
      },
    );
  }
}
