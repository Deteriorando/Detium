import 'dart:async';

import '../../features/history/domain/reading_history.dart';
import '../../features/library/domain/library_controller.dart';

/// Encaminha os eventos do leitor para o histórico de leitura e biblioteca.
///
/// O `app/` mantém o [ReadingHistory] para a Home, mas o registro de abertura e
/// de progresso fica isolado aqui para que o leitor só receba callbacks.
class ReadingHistoryRecorder {
  const ReadingHistoryRecorder({required this.history, this.library});

  final ReadingHistory history;
  final LibraryController? library;

  /// Registra a abertura de um documento no histórico e na biblioteca.
  void recordOpened(String path, String name, int pageCount, int pageNumber) {
    unawaited(
      history.recordOpened(
        path: path,
        name: name,
        pageCount: pageCount,
        pageNumber: pageNumber,
      ),
    );
    final currentLibrary = library;
    if (currentLibrary != null) {
      unawaited(
        currentLibrary
            .addFromPath(path: path, name: name)
            .then((_) {}, onError: (_) {}),
      );
    }
  }

  /// Atualiza a página atual do documento sem mudar a data de acesso.
  void updateProgress(String path, int pageNumber, int pageCount) {
    unawaited(
      history.updateProgress(
        path: path,
        pageNumber: pageNumber,
        pageCount: pageCount,
      ),
    );
  }
}
