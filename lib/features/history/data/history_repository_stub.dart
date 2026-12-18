import '../domain/reading_history_repository.dart';
import 'in_memory_history_repository.dart';

/// Web/plataformas sem IO: histórico apenas em memória por enquanto.
ReadingHistoryRepository createReadingHistoryRepository() {
  return InMemoryReadingHistoryRepository();
}
