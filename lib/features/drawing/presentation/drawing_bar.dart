import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../viewer/presentation/widgets/toolbar_button.dart';
import '../domain/drawing_controller.dart';

/// Orientação da barra de ferramentas de desenho.
enum DrawingBarLayout { horizontal, vertical }

/// Barra expansível com as ferramentas de desenho.
class DrawingBar extends StatelessWidget {
  const DrawingBar({
    super.key,
    required this.controller,
    required this.documentPath,
    required this.page,
    required this.onToolChosen,
    this.layout = DrawingBarLayout.horizontal,
  });

  final DrawingController controller;
  final String documentPath;
  final int page;

  /// Ativa o modo de desenho no leitor.
  final VoidCallback onToolChosen;

  /// No mobile a barra fica vertical e com rolagem para não crescer em altura.
  final DrawingBarLayout layout;

  @override
  Widget build(BuildContext context) {
    void choose(VoidCallback action) {
      action();
      onToolChosen();
    }

    final vertical = layout == DrawingBarLayout.vertical;

    final penButton = ToolbarButton(
      icon: Icons.draw_outlined,
      tooltip: 'Lápis',
      selected: controller.tool == DrawingTool.pen,
      onPressed: () => choose(() => controller.selectTool(DrawingTool.pen)),
    );
    final eraserButton = ToolbarButton(
      icon: Icons.auto_fix_normal,
      tooltip: 'Borracha',
      selected: controller.tool == DrawingTool.eraser,
      onPressed: () => choose(() => controller.selectTool(DrawingTool.eraser)),
    );
    final colorButtons = [
      for (final color in DrawingController.colors)
        IconButton(
          key: ValueKey('drawing-color-$color'),
          tooltip: 'Cor do traço',
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints.tightFor(width: 38, height: 38),
          padding: EdgeInsets.zero,
          onPressed: () => choose(() => controller.selectColor(color)),
          icon: Icon(
            color == controller.color
                ? Icons.radio_button_checked
                : Icons.circle,
            color: Color(color),
            shadows: const [Shadow(color: Colors.white, blurRadius: 3)],
          ),
        ),
    ];
    final eraserSlider = Slider(
      key: const ValueKey('eraser-size-slider'),
      min: DrawingController.minEraserRadius,
      max: DrawingController.maxEraserRadius,
      value: controller.eraserRadius,
      label: 'Tamanho da borracha',
      activeColor: Colors.white,
      onChanged: controller.selectEraserRadius,
    );
    // O espaço dos controles de tamanho é reservado nos dois modos para que a
    // barra não mude de dimensão ao alternar entre lápis e borracha.
    final sizeControlsSize = vertical
        ? const Size(48, 148)
        : const Size(170, 48);
    final widthButtons = [
      for (final (index, width) in DrawingController.widths.indexed)
        ToolbarButton(
          icon: Icons.circle,
          iconSize: 8.0 + index * 5,
          tooltip: const ['Traço fino', 'Traço médio', 'Traço grosso'][index],
          selected: width == controller.width,
          onPressed: () => controller.selectWidth(width),
        ),
    ];
    final sizeControls = SizedBox(
      width: sizeControlsSize.width,
      height: sizeControlsSize.height,
      child: controller.tool == DrawingTool.eraser
          ? (vertical
                ? RotatedBox(quarterTurns: 3, child: eraserSlider)
                : eraserSlider)
          : (vertical
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 2,
                    children: widthButtons,
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 2,
                    children: widthButtons,
                  )),
    );
    final historyButtons = [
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
        onPressed: () => unawaited(controller.clearPage(documentPath, page)),
      ),
    ];

    final Widget content;
    if (vertical) {
      content = SingleChildScrollView(
        key: const ValueKey('drawing-bar-scroll'),
        scrollDirection: Axis.vertical,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          spacing: 2,
          children: [
            penButton,
            eraserButton,
            const ToolbarDivider(axis: Axis.horizontal),
            ...colorButtons,
            const ToolbarDivider(axis: Axis.horizontal),
            sizeControls,
            const ToolbarDivider(axis: Axis.horizontal),
            ...historyButtons,
          ],
        ),
      );
    } else {
      content = Wrap(
        key: const ValueKey('drawing-bar-wrap'),
        spacing: 2,
        runSpacing: 4,
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          penButton,
          eraserButton,
          const ToolbarDivider(),
          ...colorButtons,
          const ToolbarDivider(),
          sizeControls,
          const ToolbarDivider(),
          ...historyButtons,
        ],
      );
    }

    final maxHeight = (MediaQuery.sizeOf(context).height * 0.36)
        .clamp(140.0, 260.0)
        .toDouble();

    return Container(
      key: const ValueKey('drawing-bar'),
      width: vertical ? 56 : null,
      constraints: vertical ? BoxConstraints(maxHeight: maxHeight) : null,
      padding: vertical
          ? const EdgeInsets.symmetric(horizontal: 4, vertical: 8)
          : const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(18),
      ),
      child: content,
    );
  }
}
