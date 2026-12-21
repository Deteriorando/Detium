import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:detium/core/database/app_database.dart';
import 'package:detium/features/history/data/sqlite_history_repository.dart';
import 'package:detium/features/history/domain/reading_history_entry.dart';
import 'package:detium/features/history/domain/reading_history_repository.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late SqliteReadingHistoryRepository repository;

  SqliteReadingHistoryRepository newRepository() {
    return SqliteReadingHistoryRepository(
      baseDirectory: tempDir.path,
      databaseFactory: databaseFactoryFfiNoIsolate,
    );
  }

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('detium_history_test_');
    repository = newRepository();
  });

  tearDown(() async {
    await repository.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  ReadingHistoryEntry entry(
    String name, {
    int lastPage = 1,
    int pageCount = 10,
    DateTime? openedAt,
  }) {
    return ReadingHistoryEntry(
      path: '${tempDir.path}/$name.pdf',
      name: '$name.pdf',
      pageCount: pageCount,
      lastPage: lastPage,
      lastOpenedAt: openedAt ?? DateTime(2026, 12, 18, 10),
    );
  }

  test('cria o banco em uma pasta database separada', () async {
    await repository.save(entry('livro'), maxEntries: 20);

    final databaseFile = File(
      '${tempDir.path}/$appDatabaseFolder/$appDatabaseFileName',
    );
    expect(await databaseFile.exists(), isTrue);
  });

  test('salva, carrega ordenado e atualiza registro existente', () async {
    final first = entry('a', lastPage: 3, openedAt: DateTime(2026, 12, 18, 9));
    final second = entry(
      'b',
      lastPage: 7,
      openedAt: DateTime(2026, 12, 18, 10),
    );

    await repository.save(first, maxEntries: 20);
    await repository.save(second, maxEntries: 20);

    var loaded = await repository.loadAll();
    expect(loaded.map((e) => e.name), ['b.pdf', 'a.pdf']);
    expect(loaded.first.lastPage, 7);
    expect(loaded.first.pageCount, 10);
    expect(loaded.first.lastOpenedAt, DateTime(2026, 12, 18, 10));

    await repository.save(first.copyWith(lastPage: 5), maxEntries: 20);
    loaded = await repository.loadAll();
    expect(loaded.length, 2);
    expect(loaded.firstWhere((e) => e.name == 'a.pdf').lastPage, 5);
  });

  test('mantém no máximo maxEntries registros', () async {
    for (var i = 0; i < 4; i++) {
      await repository.save(
        entry('livro$i', openedAt: DateTime(2026, 12, 18, 10, i)),
        maxEntries: 2,
      );
    }

    final loaded = await repository.loadAll();
    expect(loaded.map((e) => e.name), ['livro3.pdf', 'livro2.pdf']);
  });

  test('remove item e persiste entre instâncias', () async {
    await repository.save(entry('a'), maxEntries: 20);
    await repository.save(entry('b'), maxEntries: 20);
    await repository.delete(entry('a').path);
    await repository.close();

    final reopened = newRepository();
    repository = reopened;
    final loaded = await reopened.loadAll();
    expect(loaded.map((e) => e.name), ['b.pdf']);
  });

  test('funciona com a fábrica padrão (consulta em isolate)', () async {
    final isolateDir = Directory('${tempDir.path}/isolate');
    await isolateDir.create();
    final repo = SqliteReadingHistoryRepository(baseDirectory: isolateDir.path);
    addTearDown(repo.close);

    await repo.save(entry('isolado'), maxEntries: 20);
    final loaded = await repo.loadAll();
    expect(loaded.single.name, 'isolado.pdf');
  });

  test('fábrica da plataforma pode ser injetada para testes', () async {
    final repo = newRepository();
    expect(repo, isA<ReadingHistoryRepository>());
    await repo.close();
  });
}
