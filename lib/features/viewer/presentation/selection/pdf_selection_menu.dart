import 'package:flutter/gestures.dart'
    show
        GestureBinding,
        PointerCancelEvent,
        PointerDeviceKind,
        PointerDownEvent,
        PointerEvent,
        PointerMoveEvent,
        PointerUpEvent,
        kPrecisePointerHitSlop,
        kTouchSlop;
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../widgets/overlay_blur.dart';

/// Monta o menu de contexto em pt-BR para a seleção de texto.
///
/// Em PDFs sem permissão de cópia o item "Copiar" é omitido.
///
/// O widget raiz precisa continuar sendo um [Align]: o pdfrx usa esse tipo para
/// posicionar o menu. O painel em si fica compacto para que cliques fora dele
/// continuem chegando ao visualizador e fechem o menu.
///
/// A posição segue a opção [followPdf]: quando verdadeira, o menu acompanha o
/// ponto do documento ao rolar/arrastar; quando falsa, a âncora fica congelada
/// na tela por sessão ([sessionId]). Nos dois modos ele ignora arrastos e só
/// fecha com um clique fora, ao escolher uma ação ou com `Esc`.
Widget? buildPdfSelectionContextMenu(
  BuildContext context,
  PdfViewerContextMenuBuilderParams params, {
  required VoidCallback onCopy,
  required VoidCallback onSelectAll,
  VoidCallback? onAnnotate,
  VoidCallback? onMark,
  ValueChanged<int>? onPointerDown,
  int sessionId = 0,
  bool followPdf = false,
  double opacity = 1.0,
  double blur = 0.0,
}) {
  final delegate = params.textSelectionDelegate;
  final annotationItems = <_ContextMenuAction>[
    if (onMark != null &&
        params.isTextSelectionEnabled &&
        delegate.hasSelectedText)
      _ContextMenuAction(
        label: 'Marcar',
        icon: Icons.highlight_alt_rounded,
        onPressed: () {
          params.dismissContextMenu();
          onMark();
        },
      ),
    if (onAnnotate != null &&
        params.isTextSelectionEnabled &&
        delegate.hasSelectedText)
      _ContextMenuAction(
        label: 'Anotar',
        icon: Icons.note_add_outlined,
        onPressed: () {
          params.dismissContextMenu();
          onAnnotate();
        },
      ),
  ];
  final clipboardItems = <_ContextMenuAction>[
    if (params.isTextSelectionEnabled &&
        delegate.hasSelectedText &&
        delegate.isCopyAllowed)
      _ContextMenuAction(
        label: 'Copiar',
        icon: Icons.copy_rounded,
        onPressed: () {
          params.dismissContextMenu();
          onCopy();
        },
      ),
    if (params.isTextSelectionEnabled && !delegate.isSelectingAllText)
      _ContextMenuAction(
        label: 'Selecionar tudo',
        icon: Icons.select_all_rounded,
        onPressed: () {
          params.dismissContextMenu();
          onSelectAll();
        },
      ),
  ];
  final groups = [
    if (annotationItems.isNotEmpty) annotationItems,
    if (clipboardItems.isNotEmpty) clipboardItems,
  ];
  if (groups.isEmpty) return null;

  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  const screenPadding = 8.0;
  final paddingAbove = MediaQuery.paddingOf(context).top + screenPadding;

  final children = <Widget>[];
  for (var groupIndex = 0; groupIndex < groups.length; groupIndex++) {
    if (groupIndex > 0) {
      children.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Divider(
            key: const ValueKey('selection-context-menu-divider'),
            height: 1,
            thickness: 1,
            indent: 12,
            endIndent: 12,
            color: colors.outlineVariant,
          ),
        ),
      );
    }
    for (final item in groups[groupIndex]) {
      children.add(
        _SelectionContextMenuButton(
          label: item.label,
          icon: item.icon,
          onPressed: item.onPressed,
        ),
      );
    }
  }

  return Align(
    key: ValueKey('selection-context-menu-root-$sessionId'),
    alignment: Alignment.topLeft,
    child: _SelectionContextMenuPanel(
      initialAnchor: params.anchorA,
      paddingAbove: paddingAbove,
      onDismiss: params.dismissContextMenu,
      onPointerDown: onPointerDown,
      followPdf: followPdf,
      opacity: opacity,
      blur: blur,
      children: children,
    ),
  );
}

class _SelectionContextMenuPanel extends StatefulWidget {
  const _SelectionContextMenuPanel({
    required this.initialAnchor,
    required this.paddingAbove,
    required this.onDismiss,
    required this.children,
    required this.followPdf,
    this.opacity = 1.0,
    this.blur = 0.0,
    this.onPointerDown,
  });

  final Offset initialAnchor;
  final double paddingAbove;
  final VoidCallback onDismiss;
  final ValueChanged<int>? onPointerDown;
  final bool followPdf;

  /// Opacidade do fundo do menu (0.0 a 1.0).
  final double opacity;

  /// Desfoque de fundo do menu, em pixels.
  final double blur;
  final List<Widget> children;

  @override
  State<_SelectionContextMenuPanel> createState() =>
      _SelectionContextMenuPanelState();
}

class _SelectionContextMenuPanelState
    extends State<_SelectionContextMenuPanel> {
  static const double _screenPadding = 8;

  late Offset _anchor;
  late final double _paddingAbove;
  int? _outsidePointer;
  Offset? _outsideDownPosition;
  bool _outsideExceededSlop = false;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    // No modo fixo a posição fica congelada por sessão: rolagem/arrasto do PDF
    // não move o menu. Uma nova sessão (novo botão direito) cria outro widget
    // com chave própria e captura a nova posição. No modo que segue o PDF, a
    // âncora é atualizada a cada reconstrução com a nova posição do documento.
    _anchor = widget.initialAnchor;
    _paddingAbove = widget.paddingAbove;
    GestureBinding.instance.pointerRouter.addGlobalRoute(_handleGlobalPointer);
  }

  @override
  void didUpdateWidget(covariant _SelectionContextMenuPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.followPdf) {
      _anchor = widget.initialAnchor;
    }
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(
      _handleGlobalPointer,
    );
    super.dispose();
  }

  void _handleTapOutside(PointerDownEvent event) {
    _outsidePointer = event.pointer;
    _outsideDownPosition = event.position;
    _outsideExceededSlop = false;
  }

  void _handleGlobalPointer(PointerEvent event) {
    if (!mounted || event.pointer != _outsidePointer) return;
    if (event is PointerMoveEvent) {
      final down = _outsideDownPosition;
      if (down != null &&
          (event.position - down).distance > _clickSlop(event.kind)) {
        _outsideExceededSlop = true;
      }
    } else if (event is PointerUpEvent) {
      final down = _outsideDownPosition;
      final moved =
          _outsideExceededSlop ||
          (down != null &&
              (event.position - down).distance > _clickSlop(event.kind));
      _resetOutsidePointer();
      if (!moved) _dismiss();
    } else if (event is PointerCancelEvent) {
      _resetOutsidePointer();
    }
  }

  void _resetOutsidePointer() {
    _outsidePointer = null;
    _outsideDownPosition = null;
    _outsideExceededSlop = false;
  }

  static double _clickSlop(PointerDeviceKind kind) {
    return kind == PointerDeviceKind.mouse
        ? kPrecisePointerHitSlop
        : kTouchSlop;
  }

  void _dismiss() {
    if (_dismissed) return;
    _dismissed = true;
    widget.onDismiss();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final anchor = widget.followPdf ? widget.initialAnchor : _anchor;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        _screenPadding,
        _paddingAbove,
        _screenPadding,
        _screenPadding,
      ),
      child: CustomSingleChildLayout(
        delegate: _SelectionContextMenuLayoutDelegate(
          anchor: anchor - Offset(_screenPadding, _paddingAbove),
          // No modo "segue o PDF" a posição é aplicada sem prender o menu nas
          // bordas: assim ele acompanha o documento e pode sair da área visível
          // junto com o trecho, em vez de ficar grudado no rodapé/toolbar.
          keepOnScreen: !widget.followPdf,
        ),
        child: TapRegion(
          onTapOutside: _handleTapOutside,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (event) => widget.onPointerDown?.call(event.pointer),
            child: SizedBox(
              width: 272,
              child: Material(
                key: const ValueKey('selection-context-menu'),
                color: colors.surfaceContainerHigh.withValues(
                  alpha: widget.opacity,
                ),
                elevation: 8,
                shadowColor: colors.shadow.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(14),
                clipBehavior: Clip.antiAlias,
                child: OverlayBlur(
                  blur: widget.blur,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: colors.outlineVariant),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: widget.children,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ContextMenuAction {
  const _ContextMenuAction({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
}

/// Posiciona o menu a partir da âncora.
///
/// No modo fixo mantém o painel inteiro visível, como o delegate padrão do
/// Flutter. No modo que segue o PDF aplica a âncora exatamente: rolar/arrastar
/// o documento move o menu e ele pode sair da tela junto com o trecho, sem
/// ficar preso na borda inferior (onde fica a toolbar).
class _SelectionContextMenuLayoutDelegate extends SingleChildLayoutDelegate {
  const _SelectionContextMenuLayoutDelegate({
    required this.anchor,
    required this.keepOnScreen,
  });

  final Offset anchor;
  final bool keepOnScreen;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    return constraints.loosen();
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    if (!keepOnScreen) return anchor;
    final overhang = Offset(
      anchor.dx + childSize.width - size.width,
      anchor.dy + childSize.height - size.height,
    );
    return Offset(
      overhang.dx > 0 ? anchor.dx - overhang.dx : anchor.dx,
      overhang.dy > 0 ? anchor.dy - overhang.dy : anchor.dy,
    );
  }

  @override
  bool shouldRelayout(_SelectionContextMenuLayoutDelegate oldDelegate) {
    return anchor != oldDelegate.anchor ||
        keepOnScreen != oldDelegate.keepOnScreen;
  }
}

class _SelectionContextMenuButton extends StatelessWidget {
  const _SelectionContextMenuButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: InkWell(
        key: ValueKey('selection-context-menu-$label'),
        borderRadius: BorderRadius.circular(10),
        onTap: onPressed,
        hoverColor: colors.onSurface.withValues(alpha: 0.08),
        splashColor: colors.primary.withValues(alpha: 0.18),
        highlightColor: colors.onSurface.withValues(alpha: 0.06),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Icon(icon, size: 20, color: colors.onSurfaceVariant),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
