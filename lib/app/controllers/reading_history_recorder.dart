import 'dart:async';

import '../../features/history/domain/reading_history.dart';

/// Encaminha os eventos do leitor para o histórico de leitura.
///
/// O `app/` mantém o [ReadingHistory] para a Home, mas o registro de abertura e
/// de progresso fica isolado aqui para que o leitor só receba callbacks.
class ReadingHistoryRecorder {
  const ReadingHistoryRecorder({required this.history});

  final ReadingHistory history;

  /// Registra a abertura de um documento no histórico.
  void recordOpened(String path, String name, int pageCount, int pageNumber) {
    unawaited(
      history.recordOpened(
        path: path,
        name: name,
        pageCount: pageCount,
        pageNumber: pageNumber,
      ),
    );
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
