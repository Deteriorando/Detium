import 'reading_history_entry.dart';

/// Persistência do histórico de leitura (SQLite no desktop/mobile; memória em testes).
abstract interface class ReadingHistoryRepository {
  Future<List<ReadingHistoryEntry>> loadAll();

  /// Insere ou atualiza [entry] e mantém no máximo [maxEntries] registros.
  Future<void> save(ReadingHistoryEntry entry, {required int maxEntries});

  Future<void> delete(String path);

  Future<void> close();
}
