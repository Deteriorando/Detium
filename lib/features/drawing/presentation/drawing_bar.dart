import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../viewer/presentation/widgets/toolbar_button.dart';
import '../domain/drawing_controller.dart';

/// Barra expansível com as ferramentas de desenho.
class DrawingBar extends StatelessWidget {
  const DrawingBar({
    super.key,
    required this.controller,
    required this.documentPath,
    required this.page,
    required this.onToolChosen,
  });

  final DrawingController controller;
  final String documentPath;
  final int page;

  /// Ativa o modo de desenho no leitor.
  final VoidCallback onToolChosen;

  @override
  Widget build(BuildContext context) {
    void choose(VoidCallback action) {
      action();
      onToolChosen();
    }

    return Container(
      key: const ValueKey('drawing-bar'),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Wrap(
        spacing: 2,
        runSpacing: 4,
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ToolbarButton(
            icon: Icons.draw_outlined,
            tooltip: 'Lápis',
            selected: controller.tool == DrawingTool.pen,
            onPressed: () =>
                choose(() => controller.selectTool(DrawingTool.pen)),
          ),
          ToolbarButton(
            icon: Icons.auto_fix_normal,
            tooltip: 'Borracha',
            selected: controller.tool == DrawingTool.eraser,
            onPressed: () =>
                choose(() => controller.selectTool(DrawingTool.eraser)),
          ),
          const ToolbarDivider(),
          for (final color in DrawingController.colors)
            IconButton(
              key: ValueKey('drawing-color-$color'),
              tooltip: 'Cor do traço',
              visualDensity: VisualDensity.compact,
              onPressed: () => choose(() => controller.selectColor(color)),
              icon: Icon(
                color == controller.color
                    ? Icons.radio_button_checked
                    : Icons.circle,
                color: Color(color),
                shadows: const [Shadow(color: Colors.white, blurRadius: 3)],
              ),
            ),
          const ToolbarDivider(),
          if (controller.tool == DrawingTool.eraser)
            SizedBox(
              width: 170,
              child: Slider(
                key: const ValueKey('eraser-size-slider'),
                min: DrawingController.minEraserRadius,
                max: DrawingController.maxEraserRadius,
                value: controller.eraserRadius,
                label: 'Tamanho da borracha',
                activeColor: Colors.white,
                onChanged: controller.selectEraserRadius,
              ),
            )
          else
            for (final (index, width) in DrawingController.widths.indexed)
              ToolbarButton(
                icon: Icons.circle,
                iconSize: 8.0 + index * 5,
                tooltip: const [
                  'Traço fino',
                  'Traço médio',
                  'Traço grosso',
                ][index],
                selected: width == controller.width,
                onPressed: () => controller.selectWidth(width),
              ),
          const ToolbarDivider(),
          ToolbarButton(
            icon: Icons.undo,
            tooltip: 'Desfazer',
            onPressed: controller.canUndo
                ? () => unawaited(controller.undo())
                : null,
          ),
          ToolbarButton(
            icon: Icons.delete_sweep_outlined,
            tooltip: 'Limpar desenhos da página',
            onPressed: () =>
                unawaited(controller.clearPage(documentPath, page)),
          ),
        ],
      ),
    );
  }
}
