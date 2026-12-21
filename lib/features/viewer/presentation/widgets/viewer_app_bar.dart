import 'package:material_ui/material_ui.dart';

import '../../domain/pdf_engine.dart';
import 'viewer_app_bar_actions.dart';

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
                ViewerAppBarActions(
                  isAnnotationsOpen: isOpen,
                  onToggleAnnotations: onToggleAnnotations,
                  onOpenSettings: onOpenSettings,
                ),
              ],
            );
          },
        );
      },
    );
  }
}
