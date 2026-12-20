import 'package:material_ui/material_ui.dart';

import '../../domain/pdf_engine.dart';

/// AppBar que acompanha apenas o nome do arquivo aberto.
class ViewerAppBar extends StatelessWidget implements PreferredSizeWidget {
  final PdfEngine engine;
  final ValueNotifier<bool> annotationsOpen;
  final VoidCallback? onToggleAnnotations;

  /// Abre a tela separada de configurações do visualizador.
  final VoidCallback? onOpenSettings;

  const ViewerAppBar({
    super.key,
    required this.engine,
    required this.annotationsOpen,
    this.onToggleAnnotations,
    this.onOpenSettings,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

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
    return ListenableBuilder(
      listenable: engine,
      builder: (context, _) {
        return ListenableBuilder(
          listenable: annotationsOpen,
          builder: (context, _) {
            final isOpen = annotationsOpen.value;
            final colorScheme = Theme.of(context).colorScheme;
            return AppBar(
              title: Text(engine.archiveName ?? "Detium"),
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              actions: [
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
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: IconButton(
                    key: const ValueKey('toggle-annotations'),
                    tooltip: 'Anotações',
                    icon: const Icon(Icons.edit),
                    isSelected: isOpen,
                    style: _actionStyle(context, selected: isOpen),
                    onPressed: onToggleAnnotations,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
