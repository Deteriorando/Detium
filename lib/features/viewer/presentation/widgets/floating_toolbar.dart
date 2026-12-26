import 'package:material_ui/material_ui.dart';

import '../../domain/overlay_appearance.dart';
import '../../../drawing/domain/drawing_bar_side.dart';
import '../../../drawing/presentation/drawing_bar.dart';
import '../../../drawing/presentation/drawing_scope.dart';
import '../../domain/pdf_tool.dart';
import '../pdf_engine_provider.dart';
import 'floating_toolbar_actions.dart';
import 'page_jump_card.dart';
import 'overlay_blur.dart';

/// Barra de ferramentas flutuante (estilo Figma) com efeito de vidro fosco.
class FloatingToolbar extends StatefulWidget {
  const FloatingToolbar({
    super.key,
    this.opacity = ViewerOverlayAppearance.defaultToolbarOpacity,
    this.blur = ViewerOverlayAppearance.defaultToolbarBlur,
    this.isMobile = false,
    this.drawingBarSide = DrawingBarSide.left,
  });

  /// Opacidade do fundo da barra (0.0 a 1.0).
  final double opacity;

  /// Desfoque de fundo da barra, em pixels.
  final double blur;

  /// No mobile, a barra de desenho fica vertical e com rolagem.
  final bool isMobile;

  /// Lado da tela onde a barra vertical de pintura fica no mobile.
  final DrawingBarSide drawingBarSide;

  @override
  State<FloatingToolbar> createState() => _FloatingToolbarState();
}

class _FloatingToolbarState extends State<FloatingToolbar> {
  static final Object _pageJumpGroup = Object();

  bool _pageJumpOpen = false;
  bool _drawingBarOpen = false;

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
    final drawing = DrawingScope.maybeOf(context);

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
            pageJumpGroup: _pageJumpGroup,
            onTogglePageJump: _togglePageJump,
            drawingTool: drawing?.tool,
            onToggleDrawingBar: () =>
                setState(() => _drawingBarOpen = !_drawingBarOpen),
          ),
        ),
      ),
    );

    final showPageJump = _pageJumpOpen && engine.pageCount > 0;
    final path = engine.pdfFile?.path;
    final drawingBar = _drawingBarOpen && drawing != null && path != null
        ? DrawingBar(
            controller: drawing,
            documentPath: path,
            page: engine.pageNumber,
            layout: widget.isMobile
                ? DrawingBarLayout.vertical
                : DrawingBarLayout.horizontal,
            onToolChosen: () => engine.setTool(PdfTool.draw),
          )
        : null;

    final toolbarColumn = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (showPageJump)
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

    if (widget.isMobile) {
      final sideAlignment = widget.drawingBarSide == DrawingBarSide.left
          ? Alignment.centerLeft
          : Alignment.centerRight;
      return Stack(
        fit: StackFit.expand,
        children: [
          if (drawingBar != null)
            Align(
              alignment: sideAlignment,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: drawingBar,
              ),
            ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: toolbarColumn,
            ),
          ),
        ],
      );
    }

    // A estrutura é sempre a mesma e a barra de desenho é centralizada, então
    // abrir qualquer cartão não desloca a toolbar.
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (drawingBar != null)
          Padding(padding: const EdgeInsets.only(bottom: 8), child: drawingBar),
        toolbarColumn,
      ],
    );
  }
}
