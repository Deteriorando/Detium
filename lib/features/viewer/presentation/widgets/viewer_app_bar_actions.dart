import 'package:material_ui/material_ui.dart';

class ViewerAppBarActions extends StatelessWidget {
  const ViewerAppBarActions({
    super.key,
    required this.isAnnotationsOpen,
    this.isMarkingsOpen = false,
    this.onToggleAnnotations,
    this.onToggleMarkings,
    this.onOpenSettings,
  });

  final bool isAnnotationsOpen;
  final bool isMarkingsOpen;
  final VoidCallback? onToggleAnnotations;
  final VoidCallback? onToggleMarkings;
  final VoidCallback? onOpenSettings;

  /// Estilo comum dos botões do canto direito: quadrados com cantos suaves.
  ButtonStyle _actionStyle(BuildContext context, {bool selected = false}) {
    final colorScheme = Theme.of(context).colorScheme;
    return IconButton.styleFrom(
      fixedSize: const Size(40, 40),
      minimumSize: const Size(40, 40),
      padding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      backgroundColor: selected
          ? colorScheme.onPrimary.withValues(alpha: 0.22)
          : Colors.transparent,
      foregroundColor: colorScheme.onPrimary,
      hoverColor: colorScheme.onPrimary.withValues(alpha: 0.10),
      highlightColor: colorScheme.onPrimary.withValues(alpha: 0.16),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (onOpenSettings != null)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: IconButton(
              key: const ValueKey('viewer-settings'),
              tooltip: 'Configurações do visualizador',
              icon: const Icon(Icons.settings_outlined),
              style: _actionStyle(context),
              onPressed: onOpenSettings,
            ),
          ),
        if (onToggleMarkings != null)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: IconButton(
              key: const ValueKey('toggle-markings'),
              tooltip: 'Gerenciar marcações',
              icon: const Icon(Icons.highlight_alt_rounded),
              isSelected: isMarkingsOpen,
              style: _actionStyle(context, selected: isMarkingsOpen),
              onPressed: onToggleMarkings,
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: IconButton(
            key: const ValueKey('toggle-annotations'),
            tooltip: 'Anotações',
            icon: const Icon(Icons.edit),
            isSelected: isAnnotationsOpen,
            style: _actionStyle(context, selected: isAnnotationsOpen),
            onPressed: onToggleAnnotations,
          ),
        ),
      ],
    );
  }
}
