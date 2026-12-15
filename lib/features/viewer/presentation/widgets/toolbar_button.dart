import 'package:material_ui/material_ui.dart';

/// Botão de ícone usado na barra flutuante (estilo vidro fosco).
class ToolbarButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final bool selected;
  final double size;
  final double iconSize;

  const ToolbarButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.selected = false,
    this.size = 38,
    this.iconSize = 20,
  });

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null;

    final Color background = selected
        ? Colors.blue.withValues(alpha: 0.9)
        : Colors.transparent;

    final Color foreground = !enabled
        ? Colors.white.withValues(alpha: 0.3)
        : selected
            ? Colors.white
            : Colors.white.withValues(alpha: 0.85);

    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        hoverColor: Colors.white.withValues(alpha: 0.08),
        splashColor: Colors.white.withValues(alpha: 0.12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: iconSize, color: foreground),
        ),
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

/// Separador vertical entre grupos de ferramentas.
class ToolbarDivider extends StatelessWidget {
  const ToolbarDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 22,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: Colors.white.withValues(alpha: 0.18),
    );
  }
}
