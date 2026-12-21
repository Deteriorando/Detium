import 'package:material_ui/material_ui.dart';

import '../../domain/overlay_appearance.dart';
import '../pdf_engine_provider.dart';
import 'floating_toolbar_actions.dart';
import 'page_jump_card.dart';
import 'overlay_blur.dart';

/// Barra de ferramentas flutuante (estilo Figma) com efeito de vidro fosco.
class FloatingToolbar extends StatefulWidget {
  const FloatingToolbar({
    super.key,
    this.onMarkSelection,
    this.opacity = ViewerOverlayAppearance.defaultToolbarOpacity,
    this.blur = ViewerOverlayAppearance.defaultToolbarBlur,
  });

  /// Ação do botão de marcação livre. Nulo desativa o botão (ex.: testes ou
  /// leitor sem a feature de marcações injetada).
  final VoidCallback? onMarkSelection;

  /// Opacidade do fundo da barra (0.0 a 1.0).
  final double opacity;

  /// Desfoque de fundo da barra, em pixels.
  final double blur;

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

    final toolbar = OverlayBlur(
      blur: widget.blur,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: widget.opacity),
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
          child: FloatingToolbarActions(
            engine: engine,
            onMarkSelection: widget.onMarkSelection,
            pageJumpGroup: _pageJumpGroup,
            onTogglePageJump: _togglePageJump,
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
