part of 'pdf_selection_menu.dart';

class _SelectionContextMenuPanel extends StatefulWidget {
  const _SelectionContextMenuPanel({
    required this.initialAnchor,
    required this.initialAnchorB,
    required this.paddingAbove,
    required this.onDismiss,
    required this.child,
    required this.followPdf,
    required this.width,
    required this.borderRadius,
    this.advanced = false,
    this.opacity = 1.0,
    this.blur = 0.0,
    this.onPointerDown,
  });

  final Offset initialAnchor;
  final Offset? initialAnchorB;
  final double paddingAbove;
  final VoidCallback onDismiss;
  final ValueChanged<int>? onPointerDown;
  final bool followPdf;
  final bool advanced;
  final double width;
  final double borderRadius;
  final Widget child;

  /// Opacidade do fundo do menu (0.0 a 1.0).
  final double opacity;

  /// Desfoque de fundo do menu, em pixels.
  final double blur;

  @override
  State<_SelectionContextMenuPanel> createState() =>
      _SelectionContextMenuPanelState();
}

class _SelectionContextMenuPanelState
    extends State<_SelectionContextMenuPanel> {
  static const double _screenPadding = 8;

  late Offset _anchor;
  Offset? _anchorB;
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
    // com chave própria e captura a nova posição. No modo que segue o PDF (e no
    // advanced), a âncora é atualizada a cada reconstrução com a nova posição do
    // documento.
    _anchor = widget.initialAnchor;
    _anchorB = widget.initialAnchorB;
    _paddingAbove = widget.paddingAbove;
    GestureBinding.instance.pointerRouter.addGlobalRoute(_handleGlobalPointer);
  }

  @override
  void didUpdateWidget(covariant _SelectionContextMenuPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.followPdf || widget.advanced) {
      _anchor = widget.initialAnchor;
      _anchorB = widget.initialAnchorB;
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
    final useLiveAnchors = widget.advanced || widget.followPdf;
    final anchor = useLiveAnchors ? widget.initialAnchor : _anchor;
    final anchorB = useLiveAnchors ? widget.initialAnchorB : _anchorB;
    final origin = Offset(_screenPadding, _paddingAbove);
    final radius = BorderRadius.circular(widget.borderRadius);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        _screenPadding,
        _paddingAbove,
        _screenPadding,
        _screenPadding,
      ),
      child: CustomSingleChildLayout(
        delegate: _SelectionContextMenuLayoutDelegate(
          anchor: anchor - origin,
          anchorB: anchorB == null ? null : anchorB - origin,
          // No modo "segue o PDF" a posição é aplicada sem prender o menu nas
          // bordas: assim ele acompanha o documento e pode sair da área visível
          // junto com o trecho, em vez de ficar grudado no rodapé/toolbar.
          keepOnScreen: !widget.followPdf,
          advanced: widget.advanced,
        ),
        child: TapRegion(
          onTapOutside: _handleTapOutside,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (event) => widget.onPointerDown?.call(event.pointer),
            child: SizedBox(
              width: widget.width,
              child: Material(
                key: const ValueKey('selection-context-menu'),
                color: colors.surfaceContainerHigh.withValues(
                  alpha: widget.opacity,
                ),
                elevation: 8,
                shadowColor: colors.shadow.withValues(alpha: 0.45),
                borderRadius: radius,
                clipBehavior: Clip.antiAlias,
                child: OverlayBlur(
                  blur: widget.blur,
                  borderRadius: radius,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      border: Border.all(color: colors.outlineVariant),
                    ),
                    child: widget.child,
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

/// Posiciona o menu a partir da âncora.
///
/// No desktop fixo mantém o painel inteiro visível, como o delegate padrão do
/// Flutter. No modo que segue o PDF aplica a âncora exatamente: rolar/arrastar
/// o documento move o menu e ele pode sair da tela junto com o trecho, sem
/// ficar preso na borda inferior (onde fica a toolbar).
///
/// Na seleção avançada usa os dois pontos da seleção para manter o menu acima dela,
/// deslocar para baixo quando não cabe em cima e centralizar na área visível
/// quando a seleção é grande demais para caber acima ou abaixo.
class _SelectionContextMenuLayoutDelegate extends SingleChildLayoutDelegate {
  const _SelectionContextMenuLayoutDelegate({
    required this.anchor,
    required this.anchorB,
    required this.keepOnScreen,
    required this.advanced,
  });

  final Offset anchor;
  final Offset? anchorB;
  final bool keepOnScreen;
  final bool advanced;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    return constraints.loosen();
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    if (advanced) return _positionForAdvanced(size, childSize);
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

  Offset _positionForAdvanced(Size size, Size childSize) {
    final other = anchorB ?? anchor;
    final selectionTop = math.min(anchor.dy, other.dy);
    final selectionBottom = math.max(anchor.dy, other.dy);
    final selectionLeft = math.min(anchor.dx, other.dx);
    final selectionRight = math.max(anchor.dx, other.dx);

    final maxLeft = math.max(0.0, size.width - childSize.width);
    final horizontalCenter = (selectionLeft + selectionRight) / 2;
    final left = (horizontalCenter - childSize.width / 2)
        .clamp(0.0, maxLeft)
        .toDouble();

    const gap = 10.0;
    final maxTop = math.max(0.0, size.height - childSize.height);
    final spaceAbove = selectionTop - gap;
    final spaceBelow = size.height - (selectionBottom + gap);

    double top;
    if (spaceAbove >= childSize.height) {
      top = selectionTop - gap - childSize.height;
    } else if (spaceBelow >= childSize.height) {
      top = selectionBottom + gap;
    } else {
      // Seleção grande demais para caber acima ou abaixo: centraliza na parte
      // visível da seleção (que coincide com a tela quando ela ocupa tudo).
      final visibleTop = selectionTop.clamp(0.0, size.height).toDouble();
      final visibleBottom = selectionBottom.clamp(0.0, size.height).toDouble();
      top = (visibleTop + visibleBottom) / 2 - childSize.height / 2;
    }
    top = top.clamp(0.0, maxTop).toDouble();
    return Offset(left, top);
  }

  @override
  bool shouldRelayout(_SelectionContextMenuLayoutDelegate oldDelegate) {
    return anchor != oldDelegate.anchor ||
        anchorB != oldDelegate.anchorB ||
        keepOnScreen != oldDelegate.keepOnScreen ||
        advanced != oldDelegate.advanced;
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

/// Caixa compacta do menu de contexto na seleção avançada.
///
/// Mostra apenas ícones (copiar, marcar, selecionar tudo e três pontinhos).
/// As ações extras, como anotar, abrem em uma faixa interna ao tocar nos três
/// pontinhos, mantendo toda a interação dentro do mesmo painel para preservar
/// a seleção e o fechamento por clique fora.
class _CompactSelectionContextMenuBody extends StatefulWidget {
  const _CompactSelectionContextMenuBody({
    required this.primaryActions,
    required this.overflowActions,
  });

  static const double buttonSize = 48;

  final List<_ContextMenuAction> primaryActions;
  final List<_ContextMenuAction> overflowActions;

  @override
  State<_CompactSelectionContextMenuBody> createState() =>
      _CompactSelectionContextMenuBodyState();
}

class _CompactSelectionContextMenuBodyState
    extends State<_CompactSelectionContextMenuBody> {
  bool _moreOpen = false;

  @override
  Widget build(BuildContext context) {
    final hasOverflow = widget.overflowActions.isNotEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final action in widget.primaryActions)
                _CompactSelectionContextMenuIconButton(
                  keyLabel: action.label,
                  tooltip: action.tooltip ?? action.label,
                  icon: action.icon,
                  onPressed: action.onPressed,
                ),
              if (hasOverflow)
                _CompactSelectionContextMenuIconButton(
                  keyLabel: 'Mais',
                  tooltip: 'Mais opções',
                  icon: Icons.more_horiz_rounded,
                  selected: _moreOpen,
                  onPressed: () => setState(() => _moreOpen = !_moreOpen),
                ),
            ],
          ),
        ),
        if (hasOverflow && _moreOpen) ...[
          Divider(
            key: const ValueKey('selection-context-menu-more-divider'),
            height: 1,
            thickness: 1,
            indent: 8,
            endIndent: 8,
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final action in widget.overflowActions)
                  _CompactSelectionContextMenuOverflowItem(action: action),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _CompactSelectionContextMenuIconButton extends StatelessWidget {
  const _CompactSelectionContextMenuIconButton({
    required this.keyLabel,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.selected = false,
  });

  final String keyLabel;
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        key: ValueKey('selection-context-menu-$keyLabel'),
        borderRadius: BorderRadius.circular(12),
        onTap: onPressed,
        hoverColor: colors.onSurface.withValues(alpha: 0.08),
        splashColor: colors.primary.withValues(alpha: 0.18),
        highlightColor: colors.onSurface.withValues(alpha: 0.06),
        child: SizedBox(
          width: _CompactSelectionContextMenuBody.buttonSize,
          height: _CompactSelectionContextMenuBody.buttonSize,
          child: Icon(
            icon,
            size: 24,
            color: selected ? colors.primary : colors.onSurface,
          ),
        ),
      ),
    );
  }
}

class _CompactSelectionContextMenuOverflowItem extends StatelessWidget {
  const _CompactSelectionContextMenuOverflowItem({required this.action});

  final _ContextMenuAction action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return InkWell(
      key: ValueKey('selection-context-menu-${action.label}'),
      borderRadius: BorderRadius.circular(10),
      onTap: action.onPressed,
      hoverColor: colors.onSurface.withValues(alpha: 0.08),
      splashColor: colors.primary.withValues(alpha: 0.18),
      highlightColor: colors.onSurface.withValues(alpha: 0.06),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(
          children: [
            Icon(action.icon, size: 20, color: colors.onSurfaceVariant),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                action.label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
