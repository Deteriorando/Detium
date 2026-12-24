import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../domain/annotation.dart';
import '../../domain/annotations_controller.dart';
import 'annotation_card.dart';
import 'annotation_name_dialog.dart';

/// Corpo rolável com as anotações do documento aberto.
///
/// Compartilhado entre o painel lateral do desktop e o painel inferior do
/// celular para manter filtro, estados vazios e remoção idênticos.
class AnnotationsList extends StatelessWidget {
  const AnnotationsList({
    super.key,
    required this.controller,
    required this.documentPath,
    required this.onOpenAnnotation,
    this.onRemove,
    this.onEdit,
    this.padding = const EdgeInsets.all(16),
  });

  final AnnotationsController controller;
  final String? documentPath;
  final ValueChanged<Annotation> onOpenAnnotation;

  /// Remove a anotação (e, no app, as marcações vinculadas). Quando nulo, o
  /// painel remove apenas a anotação pelo controller.
  final Future<void> Function(Annotation annotation)? onRemove;

  /// Salva as alterações de título, descrição e cor da anotação. Quando nulo,
  /// o painel atualiza apenas a anotação pelo controller.
  final Future<void> Function(Annotation annotation, AnnotationDraft draft)?
  onEdit;

  final EdgeInsetsGeometry padding;

  Future<void> _editAnnotation(
    BuildContext context,
    Annotation annotation,
  ) async {
    final draft = await showDialog<AnnotationDraft>(
      context: context,
      builder: (_) => AnnotationNameDialog(
        selectedText: annotation.text,
        pageNumber: annotation.page,
        initialName: annotation.name,
        initialDescription: annotation.description,
        initialColor: annotation.color,
        isEditing: true,
      ),
    );
    if (draft == null) return;
    final edit = onEdit;
    if (edit == null) {
      await controller.update(
        annotation.id,
        name: draft.name,
        description: draft.description,
        color: draft.color,
      );
      return;
    }
    await edit(annotation, draft);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (controller.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        final path = documentPath;
        final items = path == null
            ? const <Annotation>[]
            : controller.forDocument(path);
        if (items.isEmpty) {
          return _EmptyAnnotations(hasDocument: path != null);
        }
        return ListView.separated(
          key: const ValueKey('annotations-list'),
          padding: padding,
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final annotation = items[index];
            return AnnotationCard(
              key: ValueKey('annotation-card-${annotation.id}'),
              annotation: annotation,
              onTap: () => onOpenAnnotation(annotation),
              onEdit: () => unawaited(_editAnnotation(context, annotation)),
              onRemove: () {
                final remove = onRemove;
                if (remove == null) {
                  unawaited(controller.remove(annotation.id));
                } else {
                  unawaited(remove(annotation));
                }
              },
            );
          },
        );
      },
    );
  }
}

class _EmptyAnnotations extends StatelessWidget {
  const _EmptyAnnotations({required this.hasDocument});

  final bool hasDocument;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.edit_note_outlined,
              size: 44,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: 10),
            Text(
              hasDocument
                  ? 'Nenhuma anotação neste documento.'
                  : 'Nenhum documento aberto.',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            Text(
              hasDocument
                  ? 'Selecione um texto no PDF e escolha "Anotar" no menu de contexto.'
                  : 'Abra um PDF para criar anotações.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
