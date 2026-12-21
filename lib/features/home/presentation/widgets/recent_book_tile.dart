import 'package:material_ui/material_ui.dart';

import '../../../../core/platform/app_platform.dart';
import '../../../history/domain/reading_history_entry.dart';

/// Item da lista de livros recentes na Home.
class RecentBookTile extends StatelessWidget {
  const RecentBookTile({
    super.key,
    required this.entry,
    required this.onOpen,
    required this.onRemove,
  });

  final ReadingHistoryEntry entry;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isMobile = isMobilePlatform;
    final progress = entry.pageCount > 0
        ? 'Página ${entry.resumePage} de ${entry.pageCount}'
        : 'Página ${entry.resumePage}';
    final when = formatLastOpened(entry.lastOpenedAt);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: ListTile(
        isThreeLine: !isMobile,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: const CircleAvatar(child: Icon(Icons.picture_as_pdf_outlined)),
        title: Text(entry.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // No celular, o caminho costuma ser o cache interno do app e não
            // ajuda a identificar o documento.
            if (!isMobile)
              Text(
                entry.path,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            Text(
              '$progress · $when',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.close),
          tooltip: 'Remover do histórico',
          onPressed: onRemove,
        ),
        onTap: onOpen,
      ),
    );
  }
}

/// Formata a data do último acesso em português, de forma relativa e curta.
String formatLastOpened(DateTime lastOpenedAt, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  final diff = reference.difference(lastOpenedAt);
  if (diff.inMinutes < 1) return 'agora mesmo';
  if (diff.inHours < 1) {
    final minutes = diff.inMinutes;
    return 'há $minutes ${minutes == 1 ? 'minuto' : 'minutos'}';
  }
  if (diff.inDays < 1) {
    final hours = diff.inHours;
    return 'há $hours ${hours == 1 ? 'hora' : 'horas'}';
  }
  if (diff.inDays < 7) {
    final days = diff.inDays;
    return 'há $days ${days == 1 ? 'dia' : 'dias'}';
  }
  if (diff.inDays < 30) {
    final weeks = diff.inDays ~/ 7;
    return 'há $weeks ${weeks == 1 ? 'semana' : 'semanas'}';
  }
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(lastOpenedAt.day)}/${two(lastOpenedAt.month)}/'
      '${lastOpenedAt.year}';
}
