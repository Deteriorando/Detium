import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../domain/annotation.dart';
import '../../domain/annotations_controller.dart';

/// Botão "Limpar todas" do cabeçalho dos painéis de anotações.
///
/// Pede confirmação antes de remover as anotações do documento atual.
class ClearAnnotationsButton extends StatelessWidget {
  const ClearAnnotationsButton({
    super.key,
    required this.controller,
    required this.documentPath,
    this.onRemove,
  });

  final AnnotationsController controller;
  final String? documentPath;

  /// Mesma remoção usada pelos cards (no app, apaga também o destaque).
  final Future<void> Function(Annotation annotation)? onRemove;

  Future<void> _confirmAndClear(BuildContext context, String path) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const ValueKey('clear-annotations-dialog'),
        title: const Text('Limpar todas as anotações?'),
        content: const Text(
          'Todas as anotações deste documento e os destaques delas serão '
          'removidos. As marcações livres serão preservadas.',
        ),
        actions: [
          TextButton(
            key: const ValueKey('clear-annotations-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const ValueKey('clear-annotations-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Limpar todas'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    for (final annotation in controller.forDocument(path)) {
      await (onRemove?.call(annotation) ?? controller.remove(annotation.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final path = documentPath;
        final isEmpty = path == null || controller.forDocument(path).isEmpty;
        return TextButton.icon(
          key: const ValueKey('clear-document-annotations'),
          onPressed: isEmpty
              ? null
              : () => unawaited(_confirmAndClear(context, path)),
          icon: const Icon(Icons.delete_sweep_outlined, size: 18),
          label: const Text('Limpar todas'),
        );
      },
    );
  }
}
