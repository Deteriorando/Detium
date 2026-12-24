import 'package:material_ui/material_ui.dart';

import '../../domain/pdf_engine.dart';
import 'viewer_app_bar_actions.dart';

/// AppBar que acompanha apenas o nome do arquivo aberto.
class ViewerAppBar extends StatelessWidget implements PreferredSizeWidget {
  final PdfEngine engine;
  final ValueNotifier<bool> annotationsOpen;
  final ValueNotifier<bool>? markingsOpen;
  final VoidCallback? onToggleAnnotations;
  final VoidCallback? onToggleMarkings;

  /// Abre a tela separada de configurações do visualizador.
  final VoidCallback? onOpenSettings;

  const ViewerAppBar({
    super.key,
    required this.engine,
    required this.annotationsOpen,
    this.markingsOpen,
    this.onToggleAnnotations,
    this.onToggleMarkings,
    this.onOpenSettings,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: engine,
      builder: (context, _) {
        final openNotifier = Listenable.merge([
          annotationsOpen,
          ?markingsOpen,
        ]);
        return ListenableBuilder(
          listenable: openNotifier,
          builder: (context, _) {
            final isAnnotationsOpen = annotationsOpen.value;
            final isMarkingsOpen = markingsOpen?.value ?? false;
            final colorScheme = Theme.of(context).colorScheme;

            return AppBar(
              title: Text(engine.archiveName ?? "Detium"),
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              actions: [
                ViewerAppBarActions(
                  isAnnotationsOpen: isAnnotationsOpen,
                  isMarkingsOpen: isMarkingsOpen,
                  onToggleAnnotations: onToggleAnnotations,
                  onToggleMarkings: onToggleMarkings,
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
