import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../domain/pdf_tool.dart';
import '../pdf_engine_provider.dart';
import 'page_jump_card.dart';
import 'toolbar_button.dart';

/// Barra de ferramentas flutuante (estilo Figma) com efeito de vidro fosco.
class FloatingToolbar extends StatefulWidget {
  const FloatingToolbar({super.key, this.onMarkSelection});

  /// Ação do botão de marcação livre. Nulo desativa o botão (ex.: testes ou
  /// leitor sem a feature de marcações injetada).
  final VoidCallback? onMarkSelection;

  @override
  State<FloatingToolbar> createState() => _FloatingToolbarState();
}

class _FloatingToolbarState extends State<FloatingToolbar> {
  static final Object _pageJumpGroup = Object();

  bool _pageJumpOpen = false;

  void _togglePageJump() {
    setState(() => _pageJumpOpen = !_pageJumpOpen);
  }

  void _closePageJump() {
    if (!_pageJumpOpen) return;
    setState(() => _pageJumpOpen = false);
  }

  void _jumpToPage(int page) {
    setState(() => _pageJumpOpen = false);
    PdfEngineProvider.read(context).goToPage(page);
  }

  @override
  Widget build(BuildContext context) {
    final engine = PdfEngineProvider.of(context);
    final bool selectionActive = engine.tool == PdfTool.selection;

    final toolbar = ClipRRect(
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
                  pulseOnTap: true,
                  onPressed: widget.onMarkSelection,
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
                TapRegion(
                  groupId: _pageJumpGroup,
                  child: ToolbarLabel(
                    key: const ValueKey('page-label'),
                    text: engine.pageLabel,
                    tooltip: engine.pageCount > 0 ? 'Ir para página' : null,
                    minWidth: 56,
                    onTap: engine.pageCount > 0 ? _togglePageJump : null,
                  ),
                ),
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

    final showPageJump = _pageJumpOpen && engine.pageCount > 0;
    if (!showPageJump) return toolbar;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        TapRegion(
          groupId: _pageJumpGroup,
          onTapOutside: (_) => _closePageJump(),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: PageJumpCard(
              currentPage: engine.pageNumber,
              pageCount: engine.pageCount,
              onJump: _jumpToPage,
              onCancel: _closePageJump,
            ),
          ),
        ),
        toolbar,
      ],
    );
  }
}
