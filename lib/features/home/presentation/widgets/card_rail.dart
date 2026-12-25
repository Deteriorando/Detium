import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/platform/app_platform.dart';

/// Grade horizontal de cartões quadrados com carregamento sob demanda.
///
/// A quantidade de cartões visíveis se adapta à largura disponível, mas a
/// rolagem continua horizontal em todas as plataformas. Quando há itens além
/// da área visível, setas aparecem ao passar o mouse (ou ficam visíveis no
/// celular) para avançar e voltar uma página de cartões.
class CardRail extends StatefulWidget {
  const CardRail({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  static const double spacing = 12;
  static const double arrowSize = 48;
  static const double arrowGap = 8;

  static double cardExtentFor(double width) {
    final visible = width >= 1000
        ? 5.0
        : width >= 760
        ? 4.0
        : width >= 520
        ? 3.0
        : 2.2;
    final slots = visible.ceil();
    final available = width - spacing * (slots - 1);
    return (available / visible).clamp(112.0, 190.0);
  }

  @override
  State<CardRail> createState() => _CardRailState();
}

class _CardRailState extends State<CardRail> {
  final ScrollController _controller = ScrollController();
  bool _hovered = false;
  double _scrollOffset = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_handleScroll);
  }

  @override
  void dispose() {
    _controller.removeListener(_handleScroll);
    _controller.dispose();
    super.dispose();
  }

  void _handleScroll() {
    final offset = _controller.hasClients ? _controller.offset : 0.0;
    if ((offset - _scrollOffset).abs() < 0.5) return;
    if (mounted) setState(() => _scrollOffset = offset);
  }

  Future<void> _scrollByPage(int direction, double extent) async {
    if (!_controller.hasClients) return;
    final position = _controller.position;
    final step = math.max(
      extent + CardRail.spacing,
      position.viewportDimension * 0.8,
    );
    final target = (position.pixels + direction * step)
        .clamp(position.minScrollExtent, position.maxScrollExtent)
        .toDouble();
    if ((target - position.pixels).abs() < 0.5) return;
    await _controller.animateTo(
      target,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final fullExtent = CardRail.cardExtentFor(constraints.maxWidth);
        final fullContentWidth =
            widget.itemCount * fullExtent +
            CardRail.spacing * math.max(0, widget.itemCount - 1);
        final hasOverflow = fullContentWidth > constraints.maxWidth + 0.5;
        final controlsWidth = hasOverflow
            ? (CardRail.arrowSize + CardRail.arrowGap) * 2
            : 0.0;
        final railWidth = math.max(0.0, constraints.maxWidth - controlsWidth);
        final extent = hasOverflow
            ? CardRail.cardExtentFor(railWidth)
            : fullExtent;
        final contentWidth =
            widget.itemCount * extent +
            CardRail.spacing * math.max(0, widget.itemCount - 1);
        final maxScroll = math.max(0.0, contentWidth - railWidth);
        final controlsVisible = hasOverflow && (_hovered || isMobilePlatform);
        final canScrollBack =
            (_controller.hasClients ? _controller.offset : _scrollOffset) > 0.5;
        final canScrollForward =
            (_controller.hasClients ? _controller.offset : _scrollOffset) <
            maxScroll - 0.5;

        Widget buildArrow({
          required Key key,
          required String tooltip,
          required IconData icon,
          required VoidCallback? onPressed,
        }) {
          return ExcludeSemantics(
            excluding: !controlsVisible,
            child: IgnorePointer(
              ignoring: !controlsVisible,
              child: AnimatedOpacity(
                opacity: controlsVisible ? 1 : 0,
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeOut,
                child: SizedBox(
                  width: CardRail.arrowSize,
                  child: Center(
                    child: _RailArrow(
                      key: key,
                      tooltip: tooltip,
                      icon: icon,
                      onPressed: onPressed,
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        return MouseRegion(
          onEnter: (_) {
            if (!_hovered) setState(() => _hovered = true);
          },
          onExit: (_) {
            if (_hovered) setState(() => _hovered = false);
          },
          child: SizedBox(
            height: extent,
            child: Row(
              children: [
                if (hasOverflow) ...[
                  buildArrow(
                    key: const ValueKey('card-rail-previous'),
                    tooltip: 'Mover para a esquerda',
                    icon: Icons.chevron_left_rounded,
                    onPressed: canScrollBack
                        ? () => _scrollByPage(-1, extent)
                        : null,
                  ),
                  const SizedBox(width: CardRail.arrowGap),
                ],
                Expanded(
                  child: ListView.separated(
                    controller: _controller,
                    scrollDirection: Axis.horizontal,
                    itemCount: widget.itemCount,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: CardRail.spacing),
                    itemBuilder: (context, index) {
                      return SizedBox.square(
                        dimension: extent,
                        child: widget.itemBuilder(context, index),
                      );
                    },
                  ),
                ),
                if (hasOverflow) ...[
                  const SizedBox(width: CardRail.arrowGap),
                  buildArrow(
                    key: const ValueKey('card-rail-next'),
                    tooltip: 'Mover para a direita',
                    icon: Icons.chevron_right_rounded,
                    onPressed: canScrollForward
                        ? () => _scrollByPage(1, extent)
                        : null,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RailArrow extends StatelessWidget {
  const _RailArrow({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton.filledTonal(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon),
      iconSize: 28,
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(
        minimumSize: const Size(48, 48),
        maximumSize: const Size(48, 48),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor: scheme.surfaceContainerHighest.withValues(alpha: 0.92),
        foregroundColor: scheme.onSurface,
        disabledBackgroundColor: scheme.surfaceContainerHighest.withValues(
          alpha: 0.55,
        ),
      ),
    );
  }
}
