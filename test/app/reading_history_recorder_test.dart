import 'package:flutter_test/flutter_test.dart';

import 'package:detium/app/controllers/reading_history_recorder.dart';
import 'package:detium/features/history/data/in_memory_history_repository.dart';
import 'package:detium/features/history/domain/reading_history.dart';

void main() {
  test('registra abertura e progresso no histórico de leitura', () async {
    final repository = InMemoryReadingHistoryRepository();
    final history = ReadingHistory(
      repository: repository,
      now: () => DateTime(2026, 12, 21, 10),
    );
    addTearDown(history.dispose);
    await history.load();

    final recorder = ReadingHistoryRecorder(history: history);
    recorder.recordOpened('/tmp/livro.pdf', 'livro.pdf', 20, 3);

    expect(history.entries, hasLength(1));
    expect(history.entries.single.path, '/tmp/livro.pdf');
    expect(history.entries.single.lastPage, 3);

    recorder.updateProgress('/tmp/livro.pdf', 7, 20);
    expect(history.entries.single.lastPage, 7);

    // Aguarda as gravações enfileiradas no repositório em memória.
    await history.close();
    final persisted = await repository.loadAll();
    expect(persisted.single.lastPage, 7);
  });
}
