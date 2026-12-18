import '../domain/reading_history_repository.dart';
import 'sqlite_history_repository.dart';

/// Desktop/mobile (IO): histórico persistido em SQLite.
ReadingHistoryRepository createReadingHistoryRepository() {
  return SqliteReadingHistoryRepository();
}
