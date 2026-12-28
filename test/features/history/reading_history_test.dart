import 'package:flutter_test/flutter_test.dart';

import 'package:detium/features/history/data/in_memory_history_repository.dart';
import 'package:detium/features/history/domain/reading_history.dart';
import 'package:detium/features/history/domain/reading_history_entry.dart';

void main() {
  group('ReadingHistoryEntry', () {
    test('resumePage fica entre 1 e o total de páginas', () {
      final entry = ReadingHistoryEntry(
        path: '/tmp/a.pdf',
        name: 'a.pdf',
        pageCount: 10,
        lastPage: 99,
        lastOpenedAt: DateTime(2026, 1, 1),
      );
      expect(entry.resumePage, 10);
      expect(entry.copyWith(lastPage: 0).resumePage, 1);
    });

    test('sem contagem de páginas volta para a página 1', () {
      final entry = ReadingHistoryEntry(
        path: '/tmp/a.pdf',
        name: 'a.pdf',
        pageCount: 0,
        lastPage: 5,
        lastOpenedAt: DateTime(2026, 1, 1),
      );
      expect(entry.resumePage, 1);
    });
  });

  group('ReadingHistory', () {
    late InMemoryReadingHistoryRepository repository;
    late DateTime now;
    late ReadingHistory history;

    setUp(() {
      repository = InMemoryReadingHistoryRepository();
      now = DateTime(2026, 12, 18, 10);
      history = ReadingHistory(repository: repository, now: () => now);
    });

    tearDown(() => history.dispose());

    test('carrega vazio e sai do estado de loading', () async {
      expect(history.isLoading, isTrue);
      await history.load();
      expect(history.isLoading, isFalse);
      expect(history.entries, isEmpty);
    });

    test(
      'registra abertura, ordena por último acesso e atualiza progresso',
      () async {
        await history.load();

        await history.recordOpened(
          path: '/tmp/a.pdf',
          name: 'a.pdf',
          pageCount: 10,
          pageNumber: 2,
        );
        now = now.add(const Duration(minutes: 5));
        await history.recordOpened(
          path: '/tmp/b.pdf',
          name: 'b.pdf',
          pageCount: 20,
          pageNumber: 1,
        );

        expect(history.entries.map((e) => e.name), ['b.pdf', 'a.pdf']);

        await history.updateProgress(
          path: '/tmp/a.pdf',
          pageNumber: 5,
          pageCount: 10,
        );
        final a = history.entries.firstWhere((e) => e.path == '/tmp/a.pdf');
        expect(a.lastPage, 5);
        expect(a.lastOpenedAt, DateTime(2026, 12, 18, 10));

        // Reabrir move o livro para o topo e atualiza a data.
        now = now.add(const Duration(minutes: 1));
        await history.recordOpened(
          path: '/tmp/a.pdf',
          name: 'a.pdf',
          pageCount: 10,
          pageNumber: 5,
        );
        expect(history.entries.first.path, '/tmp/a.pdf');
        expect(
          history.entries.first.lastOpenedAt,
          DateTime(2026, 12, 18, 10, 6),
        );
        expect(history.entries.length, 2);
      },
    );

    test('limita a quantidade de itens e remove os mais antigos', () async {
      history.dispose();
      history = ReadingHistory(
        repository: repository,
        maxEntries: 2,
        now: () => now,
      );
      await history.load();

      for (final name in ['a', 'b', 'c']) {
        await history.recordOpened(
          path: '/tmp/$name.pdf',
          name: '$name.pdf',
          pageCount: 5,
          pageNumber: 1,
        );
        now = now.add(const Duration(seconds: 1));
      }

      expect(history.entries.map((e) => e.name), ['c.pdf', 'b.pdf']);
      final persisted = await repository.loadAll();
      expect(persisted.map((e) => e.name), unorderedEquals(['b.pdf', 'c.pdf']));
    });

    test('remove item do histórico e do repositório', () async {
      await history.load();
      await history.recordOpened(
        path: '/tmp/a.pdf',
        name: 'a.pdf',
        pageCount: 5,
        pageNumber: 1,
      );
      await history.remove('/tmp/a.pdf');

      expect(history.entries, isEmpty);
      expect(await repository.loadAll(), isEmpty);
    });

    test('associa páginas e remoções pelo caminho normalizado', () async {
      await history.load();
      await history.recordOpened(
        path: '/tmp/dir/../a.pdf',
        name: 'a.pdf',
        pageCount: 10,
        pageNumber: 2,
      );
      await history.updateProgress(
        path: '/tmp/a.pdf',
        pageNumber: 6,
        pageCount: 10,
      );

      expect(history.findByPath('/tmp/./a.pdf')?.resumePage, 6);

      now = now.add(const Duration(minutes: 1));
      await history.recordOpened(
        path: '/tmp//a.pdf',
        name: 'a.pdf',
        pageCount: 10,
        pageNumber: 7,
      );
      expect(history.entries, hasLength(1));
      expect(history.entries.single.path, '/tmp/dir/../a.pdf');
      expect(history.entries.single.resumePage, 7);

      await history.remove('/tmp/a.pdf');
      expect(history.entries, isEmpty);
      expect(await repository.loadAll(), isEmpty);
    });

    test('descarta duplicatas do mesmo documento ao carregar', () async {
      await repository.save(
        ReadingHistoryEntry(
          path: '/tmp/dir/../a.pdf',
          name: 'a.pdf',
          pageCount: 10,
          lastPage: 2,
          lastOpenedAt: DateTime(2026, 12, 18, 9),
        ),
        maxEntries: 20,
      );
      await repository.save(
        ReadingHistoryEntry(
          path: '/tmp/a.pdf',
          name: 'a.pdf',
          pageCount: 10,
          lastPage: 8,
          lastOpenedAt: DateTime(2026, 12, 18, 10),
        ),
        maxEntries: 20,
      );

      await history.load();

      expect(history.entries, hasLength(1));
      expect(history.entries.single.path, '/tmp/a.pdf');
      expect(history.entries.single.resumePage, 8);
      expect(await repository.loadAll(), hasLength(1));
    });

    test(
      'progresso é persistido e sobrevive a um novo ReadingHistory',
      () async {
        await history.load();
        await history.recordOpened(
          path: '/tmp/a.pdf',
          name: 'a.pdf',
          pageCount: 12,
          pageNumber: 1,
        );
        await history.updateProgress(
          path: '/tmp/a.pdf',
          pageNumber: 8,
          pageCount: 12,
        );

        final reloaded = ReadingHistory(repository: repository);
        addTearDown(reloaded.dispose);
        await reloaded.load();
        final entry = reloaded.entries.single;
        expect(entry.resumePage, 8);
        expect(entry.pageCount, 12);
      },
    );
  });
}
