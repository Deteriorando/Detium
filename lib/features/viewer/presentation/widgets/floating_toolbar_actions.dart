import 'package:detium/features/viewer/domain/pdf_engine.dart';
import 'package:detium/features/viewer/domain/pdf_tool.dart';
import 'package:material_ui/material_ui.dart';

import '../../../drawing/domain/drawing_controller.dart';
import 'toolbar_button.dart';

class FloatingToolbarActions extends StatelessWidget {
  const FloatingToolbarActions({
    super.key,
    required this.engine,
    required this.pageJumpGroup,
    required this.onTogglePageJump,
    this.drawingTool,
    this.onToggleDrawingBar,
  });

  final PdfEngine engine;
  final Object pageJumpGroup;
  final VoidCallback onTogglePageJump;

  /// Ferramenta de desenho atual; nulo esconde os botões de desenho.
  final DrawingTool? drawingTool;
  final VoidCallback? onToggleDrawingBar;

  @override
  Widget build(BuildContext context) {
    final selectionActive = engine.tool == PdfTool.selection;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ToolbarButton(
            icon: Icons.pan_tool_outlined,
            tooltip: 'Mover (arrastar página)',
            selected: engine.tool == PdfTool.pan,
            onPressed: () => engine.setTool(PdfTool.pan),
          ),
          ToolbarButton(
            icon: Icons.text_fields,
            tooltip: 'Selecionar texto',
            selected: selectionActive,
            onPressed: () => engine.setTool(PdfTool.selection),
          ),
          if (drawingTool != null) ...[
            ToolbarButton(
              key: const ValueKey('drawing-button'),
              icon: drawingTool == DrawingTool.eraser
                  ? Icons.auto_fix_normal
                  : Icons.draw_outlined,
              tooltip: drawingTool == DrawingTool.eraser
                  ? 'Usar borracha'
                  : 'Desenhar',
              selected: engine.tool == PdfTool.draw,
              onPressed: () => engine.setTool(PdfTool.draw),
            ),
            ToolbarButton(
              key: const ValueKey('drawing-bar-button'),
              icon: Icons.arrow_drop_up,
              tooltip: 'Ferramentas de desenho',
              size: 26,
              onPressed: onToggleDrawingBar,
            ),
          ],
          const ToolbarDivider(),
          ToolbarButton(
            icon: Icons.remove,
            tooltip: 'Diminuir zoom',
            onPressed: engine.canZoomOut ? engine.zoomOut : null,
          ),
          ToolbarLabel(
            text: engine.zoomLabel,
            tooltip: 'Restaurar zoom (100%)',
            onTap: engine.resetZoom,
          ),
          ToolbarButton(
            icon: Icons.add,
            tooltip: 'Aumentar zoom',
            onPressed: engine.canZoomIn ? engine.zoomIn : null,
          ),
          const ToolbarDivider(),
          ToolbarButton(
            icon: Icons.chevron_left,
            tooltip: 'Página anterior',
            onPressed: engine.canGoPreviousPage ? engine.previousPage : null,
          ),
          TapRegion(
            groupId: pageJumpGroup,
            child: ToolbarLabel(
              key: const ValueKey('page-label'),
              text: engine.pageLabel,
              tooltip: engine.pageCount > 0 ? 'Ir para página' : null,
              minWidth: 56,
              onTap: engine.pageCount > 0 ? onTogglePageJump : null,
            ),
          ),
          ToolbarButton(
            icon: Icons.chevron_right,
            tooltip: 'Próxima página',
            onPressed: engine.canGoNextPage ? engine.nextPage : null,
          ),
        ],
      ),
    );
  }
}
