import '../domain/reading_history_repository.dart';
import 'history_repository_stub.dart'
    if (dart.library.io) 'history_repository_io.dart'
    as platform;

/// Cria o repositório do histórico conforme a plataforma.
ReadingHistoryRepository createReadingHistoryRepository() {
  return platform.createReadingHistoryRepository();
}
