import 'package:material_ui/material_ui.dart';

import '../../domain/pdf_engine.dart';

/// AppBar que acompanha apenas o nome do arquivo aberto.
class ViewerAppBar extends StatelessWidget implements PreferredSizeWidget {
  final PdfEngine engine;
  final ValueNotifier<bool> annotationsOpen;
  final VoidCallback? onToggleAnnotations;

  const ViewerAppBar({
    super.key,
    required this.engine,
    required this.annotationsOpen,
    this.onToggleAnnotations,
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
            return AppBar(
              title: Text(engine.archiveName ?? "Detium"),
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: IconButton(
                    key: const ValueKey('toggle-annotations'),
                    tooltip: 'Anotações',
                    icon: const Icon(Icons.edit),
                    isSelected: isOpen,
                    style: IconButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                      backgroundColor: isOpen
                          ? Colors.white.withValues(alpha: 0.22)
                          : null,
                    ),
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
