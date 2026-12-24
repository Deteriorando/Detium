import 'package:material_ui/material_ui.dart';

import '../../domain/annotation.dart';

/// Formata o horário de criação de forma estática (`dd/MM/aaaa HH:mm`).
String formatAnnotationCreatedAt(DateTime createdAt) {
  String twoDigits(int value) => value.toString().padLeft(2, '0');
  return '${twoDigits(createdAt.day)}/${twoDigits(createdAt.month)}/'
      '${createdAt.year} ${twoDigits(createdAt.hour)}:'
      '${twoDigits(createdAt.minute)}';
}

/// Card clicável de uma anotação no painel lateral.
class AnnotationCard extends StatelessWidget {
  const AnnotationCard({
    super.key,
    required this.annotation,
    required this.onTap,
    this.onRemove,
    this.onEdit,
  });

  final Annotation annotation;
  final VoidCallback onTap;
  final VoidCallback? onRemove;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = annotation.text.trim();
    final description = annotation.description.trim();
    final accent = Color(annotation.color.argb | 0xFF000000);

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.sticky_note_2_outlined, size: 18, color: accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      annotation.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (onEdit != null) ...[
                    const SizedBox(width: 4),
                    IconButton(
                      key: ValueKey('edit-annotation-${annotation.id}'),
                      tooltip: 'Editar anotação',
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      onPressed: onEdit,
                      style: IconButton.styleFrom(
                        foregroundColor: colors.outline,
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(32, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                  if (onRemove != null) ...[
                    const SizedBox(width: 4),
                    IconButton(
                      key: ValueKey('remove-annotation-${annotation.id}'),
                      tooltip: 'Remover anotação',
                      icon: const Icon(Icons.delete_outline, size: 18),
                      onPressed: onRemove,
                      style: IconButton.styleFrom(
                        foregroundColor: colors.outline,
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(32, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                ],
              ),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurface,
                  ),
                ),
              ],
              if (text.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  text,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.menu_book_outlined,
                    size: 15,
                    color: colors.outline,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Página ${annotation.page}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.outline,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.schedule, size: 15, color: colors.outline),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      formatAnnotationCreatedAt(annotation.createdAt),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.outline,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
