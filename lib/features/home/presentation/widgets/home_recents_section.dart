import 'package:material_ui/material_ui.dart';

import '../../../history/domain/reading_history.dart';
import '../../../history/domain/reading_history_entry.dart';
import 'home_section.dart';
import 'recent_book_tile.dart';

/// Lista de documentos abertos recentemente.
class HomeRecentsSection extends StatelessWidget {
  const HomeRecentsSection({
    super.key,
    required this.history,
    required this.onOpenEntry,
    required this.onRemoveEntry,
  });

  final ReadingHistory history;
  final void Function(ReadingHistoryEntry entry) onOpenEntry;
  final void Function(String path) onRemoveEntry;

  @override
  Widget build(BuildContext context) {
    return HomeSection(
      title: 'Recentes',
      child: HomeSectionInset(
        child: ListenableBuilder(
          listenable: history,
          builder: (context, _) {
            if (history.isLoading) {
              return const HomeSectionLoading();
            }
            final entries = history.entries;
            if (entries.isEmpty) {
              return const HomeEmptyHistory();
            }
            return Column(
              children: [
                for (final entry in entries)
                  RecentBookTile(
                    entry: entry,
                    onOpen: () => onOpenEntry(entry),
                    onRemove: () => onRemoveEntry(entry.path),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
