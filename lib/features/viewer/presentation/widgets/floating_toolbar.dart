import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../domain/pdf_tool.dart';
import '../pdf_engine_provider.dart';
import 'toolbar_button.dart';

/// Barra de ferramentas flutuante (estilo Figma) com efeito de vidro fosco.
class FloatingToolbar extends StatelessWidget {
  const FloatingToolbar({super.key, this.onMarkSelection});

  /// Ação do botão de marcação livre. Nulo desativa o botão (ex.: testes ou
  /// leitor sem a feature de marcações injetada).
  final VoidCallback? onMarkSelection;

  @override
  Widget build(BuildContext context) {
    final engine = PdfEngineProvider.of(context);
    final bool selectionActive = engine.tool == PdfTool.selection;

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            boxShadow: const [
              BoxShadow(
                color: Colors.black38,
                blurRadius: 20,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ToolbarButton(
                  icon: Icons.pan_tool_outlined,
                  tooltip: 'Mover (arrastar página)',
                  selected: !selectionActive,
                  onPressed: () => engine.setTool(PdfTool.pan),
                ),
                ToolbarButton(
                  icon: Icons.text_fields,
                  tooltip: 'Selecionar texto',
                  selected: selectionActive,
                  onPressed: () => engine.setTool(PdfTool.selection),
                ),
                ToolbarButton(
                  key: const ValueKey('create-free-marking'),
                  icon: Icons.highlight_alt,
                  tooltip: 'Marcar seleção',
                  onPressed: onMarkSelection,
                ),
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
                  onPressed: engine.canGoPreviousPage
                      ? engine.previousPage
                      : null,
                ),
                ToolbarLabel(text: engine.pageLabel, minWidth: 56),
                ToolbarButton(
                  icon: Icons.chevron_right,
                  tooltip: 'Próxima página',
                  onPressed: engine.canGoNextPage ? engine.nextPage : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
