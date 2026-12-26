import 'package:material_ui/material_ui.dart';

/// Botão de ícone usado na barra flutuante (estilo vidro fosco).
class ToolbarButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final bool selected;
  final double size;
  final double iconSize;

  /// Dispara uma animação curta de escala/brilho ao ser tocado.
  final bool pulseOnTap;

  const ToolbarButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.selected = false,
    this.size = 38,
    this.iconSize = 20,
    this.pulseOnTap = false,
  });

  @override
  State<ToolbarButton> createState() => _ToolbarButtonState();
}

class _ToolbarButtonState extends State<ToolbarButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _scale;
  late final Animation<double> _glow;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: 1.0,
          end: 1.16,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.16,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 60,
      ),
    ]).animate(_pulseController);
    _glow = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 60),
    ]).animate(_pulseController);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _handleTap() {
    final onPressed = widget.onPressed;
    if (onPressed == null) return;
    if (widget.pulseOnTap) {
      _pulseController.forward(from: 0);
    }
    onPressed();
  }

  @override
  Widget build(BuildContext context) {
    final bool enabled = widget.onPressed != null;

    // Só o destaque da ferramenta selecionada segue a cor do app; a barra
    // continua preta.
    final colors = Theme.of(context).colorScheme;

    final Color background = widget.selected
        ? colors.primary
        : Colors.transparent;

    final Color foreground = !enabled
        ? Colors.white.withValues(alpha: 0.3)
        : widget.selected
        ? colors.onPrimary
        : Colors.white.withValues(alpha: 0.85);

    final button = AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(widget.icon, size: widget.iconSize, color: foreground),
    );

    return Tooltip(
      message: widget.tooltip,
      child: InkWell(
        onTap: _handleTap,
        borderRadius: BorderRadius.circular(10),
        hoverColor: Colors.white.withValues(alpha: 0.08),
        splashColor: Colors.white.withValues(alpha: 0.12),
        child: widget.pulseOnTap
            ? AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  final glow = _glow.value;
                  return Transform.scale(
                    key: const ValueKey('toolbar-button-pulse'),
                    scale: _scale.value,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        if (glow > 0)
                          Container(
                            width: widget.size,
                            height: widget.size,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.white.withValues(
                                    alpha: 0.35 * glow,
                                  ),
                                  blurRadius: 10 * glow,
                                  spreadRadius: 2 * glow,
                                ),
                              ],
                            ),
                          ),
                        child!,
                      ],
                    ),
                  );
                },
                child: button,
              )
            : button,
      ),
    );
  }
}

/// Texto central (zoom atual, página atual) que pode ser clicável.
class ToolbarLabel extends StatelessWidget {
  final String text;
  final String? tooltip;
  final VoidCallback? onTap;
  final double minWidth;

  const ToolbarLabel({
    super.key,
    required this.text,
    this.tooltip,
    this.onTap,
    this.minWidth = 44,
  });

  @override
  Widget build(BuildContext context) {
    final label = Container(
      constraints: BoxConstraints(minWidth: minWidth),
      height: 38,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );

    if (onTap == null) return label;

    return Tooltip(
      message: tooltip ?? '',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        hoverColor: Colors.white.withValues(alpha: 0.08),
        child: label,
      ),
    );
  }
}

/// Separador entre grupos de ferramentas.
class ToolbarDivider extends StatelessWidget {
  const ToolbarDivider({super.key, this.axis = Axis.vertical});

  /// Orientação da linha separadora: vertical em barras horizontais e
  /// horizontal em barras verticais.
  final Axis axis;

  @override
  Widget build(BuildContext context) {
    final color = Colors.white.withValues(alpha: 0.18);
    if (axis == Axis.horizontal) {
      return Container(
        width: 22,
        height: 1,
        margin: const EdgeInsets.symmetric(vertical: 6),
        color: color,
      );
    }
    return Container(
      width: 1,
      height: 22,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: color,
    );
  }
}
