import '../domain/reading_history_entry.dart';
import '../domain/reading_history_repository.dart';

/// Repositório em memória (usado na web por enquanto e em testes).
///
/// Reproduz a mesma semântica do SQLite (ordenação, limite e remoção) sem
/// tocar no disco.
class InMemoryReadingHistoryRepository implements ReadingHistoryRepository {
  final Map<String, ReadingHistoryEntry> _entries = {};

  @override
  Future<List<ReadingHistoryEntry>> loadAll() async {
    return _entries.values.toList(growable: false);
  }

  @override
  Future<void> save(
    ReadingHistoryEntry entry, {
    required int maxEntries,
  }) async {
    _entries[entry.path] = entry;
    if (_entries.length <= maxEntries) return;
    final ordered = _entries.values.toList()
      ..sort((a, b) => b.lastOpenedAt.compareTo(a.lastOpenedAt));
    for (final removed in ordered.skip(maxEntries)) {
      _entries.remove(removed.path);
    }
  }

  @override
  Future<void> delete(String path) async {
    _entries.remove(path);
  }

  @override
  Future<void> close() async {}
}
