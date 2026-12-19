import '../domain/reading_history_repository.dart';
import 'sqlite_history_repository.dart';

/// Cria o repositório do histórico persistido em SQLite (desktop e mobile).
ReadingHistoryRepository createReadingHistoryRepository() {
  return SqliteReadingHistoryRepository();
}
