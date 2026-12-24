import 'package:material_ui/material_ui.dart';

import '../../domain/marking.dart';
import '../../domain/marking_entry.dart';

/// Card de um registro de marcação no gerenciamento do documento atual.
///
/// Exibe informações tolerantes: registros antigos/inválidos também aparecem e
/// podem ser removidos individualmente.
class MarkingManagementCard extends StatelessWidget {
  const MarkingManagementCard({
    super.key,
    required this.entry,
    required this.onRemove,
    this.onTap,
    this.color,
  });

  final MarkingEntry entry;
  final VoidCallback onRemove;

  /// Leva o leitor até o trecho. Nulo quando o card não é clicável.
  final VoidCallback? onTap;

  /// Substitui a cor salva na exibição.
  final MarkingColor? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final markingColor = this.color ?? entry.color;
    final color = Color(markingColor.argb);
    final text = entry.text;
    final page = entry.page;
    final mode = entry.mode;
    final icon = switch (mode) {
      MarkingMode.free => Icons.highlight_alt_rounded,
      MarkingMode.annotation => Icons.sticky_note_2_outlined,
      null => Icons.warning_amber_rounded,
    };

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
          padding: const EdgeInsets.fromLTRB(12, 10, 6, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Icon(icon, size: 18, color: colors.primary),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        entry.typeLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    key: ValueKey('remove-marking-${entry.key}'),
                    tooltip: 'Remover marcação',
                    icon: const Icon(Icons.delete_outline, size: 18),
                    onPressed: onRemove,
                    style: IconButton.styleFrom(
                      foregroundColor: colors.outline,
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(36, 36),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.outlineVariant),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    markingColor.label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(
                    Icons.menu_book_outlined,
                    size: 15,
                    color: colors.outline,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      page == null ? 'Página desconhecida' : 'Página $page',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.outline,
                      ),
                    ),
                  ),
                ],
              ),
              if (text != null) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Text(
                    text,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
              if (entry.isProblematic) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Text(
                    'Registro com dados incompletos ou inválidos.',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.error,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
