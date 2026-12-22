import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:detium/core/database/app_database.dart';
import 'package:detium/features/history/data/sqlite_history_repository.dart';
import 'package:detium/features/history/domain/reading_history_entry.dart';
import 'package:detium/features/library/data/sqlite_library_repository.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late SqliteLibraryRepository repository;

  SqliteLibraryRepository newRepository() {
    return SqliteLibraryRepository(
      baseDirectory: tempDir.path,
      databaseFactory: databaseFactoryFfiNoIsolate,
    );
  }

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('detium_library_test_');
    repository = newRepository();
  });

  tearDown(() async {
    await repository.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('cadastra, ordena por nome e persiste entre instâncias', () async {
    final beta = await repository.upsert(
      path: '${tempDir.path}/beta.pdf',
      name: 'Beta.pdf',
      fileSize: 120,
      modifiedAt: DateTime(2026, 12, 18, 10),
      addedAt: DateTime(2026, 12, 18, 9),
    );
    final alfa = await repository.upsert(
      path: '${tempDir.path}/alfa.pdf',
      name: 'alfa.pdf',
      addedAt: DateTime(2026, 12, 18, 8),
    );
    expect(beta.isFavorite, isFalse);
    expect(alfa.id, isNot(beta.id));

    final loaded = await repository.loadAll();
    expect(loaded.map((d) => d.name), ['alfa.pdf', 'Beta.pdf']);
    expect(loaded.last.fileSize, 120);
    expect(loaded.last.modifiedAt, DateTime(2026, 12, 18, 10));

    expect(loaded.first.addedAt, DateTime(2026, 12, 18, 8));

    await repository.close();
    final reopened = newRepository();
    repository = reopened;
    expect((await reopened.loadAll()).length, 2);
  });

  test('upsert atualiza metadados sem duplicar nem perder favorito', () async {
    final created = await repository.upsert(
      path: '${tempDir.path}/livro.pdf',
      name: 'livro.pdf',
      fileSize: 10,
      addedAt: DateTime(2026, 1, 1),
    );
    await repository.setFavorite(created.id, favorite: true);

    final updated = await repository.upsert(
      path: '${tempDir.path}/livro.pdf',
      name: 'livro renomeado.pdf',
      fileSize: 20,
      modifiedAt: DateTime(2026, 2, 2),
    );

    expect(updated.id, created.id);
    expect(updated.isFavorite, isTrue);
    expect(updated.addedAt, DateTime(2026, 1, 1));
    expect(updated.name, 'livro renomeado.pdf');
    expect(updated.fileSize, 20);
    expect((await repository.loadAll()).length, 1);
  });

  test(
    'consulta somente favoritos e alterna is_favorite no registro',
    () async {
      final a = await repository.upsert(
        path: '${tempDir.path}/a.pdf',
        name: 'A.pdf',
      );
      final b = await repository.upsert(
        path: '${tempDir.path}/b.pdf',
        name: 'B.pdf',
      );
      await repository.upsert(path: '${tempDir.path}/c.pdf', name: 'C.pdf');

      await repository.setFavorite(b.id, favorite: true);
      await repository.setFavorite(a.id, favorite: true);

      final favorites = await repository.loadFavorites();
      expect(favorites.map((d) => d.name), ['A.pdf', 'B.pdf']);
      expect(favorites.every((d) => d.isFavorite), isTrue);
      expect((await repository.loadAll()).length, 3);

      await repository.setFavorite(a.id, favorite: false);
      expect((await repository.loadFavorites()).map((d) => d.name), ['B.pdf']);
      expect((await repository.loadAll()).length, 3);
    },
  );

  test('remove documento', () async {
    final created = await repository.upsert(
      path: '${tempDir.path}/a.pdf',
      name: 'A.pdf',
    );
    await repository.delete(created.id);
    expect(await repository.loadAll(), isEmpty);
  });

  test('migra banco v1 preservando dados e adicionando is_favorite', () async {
    await repository.close();
    final databaseFolder = Directory('${tempDir.path}/$appDatabaseFolder');
    await databaseFolder.create(recursive: true);
    final dbPath = '${databaseFolder.path}/$appDatabaseFileName';

    final legacy = await databaseFactoryFfiNoIsolate.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
CREATE TABLE reading_history (
  path TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  page_count INTEGER NOT NULL DEFAULT 0,
  last_page INTEGER NOT NULL DEFAULT 1,
  last_opened_at INTEGER NOT NULL
)
''');
          // Tabela legada de documentos sem a coluna de favorito.
          await db.execute('''
CREATE TABLE pdfs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  path TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  file_size INTEGER,
  modified_at INTEGER,
  content_hash TEXT,
  added_at INTEGER
)
''');
        },
      ),
    );
    await legacy.insert('reading_history', {
      'path': '/tmp/antigo.pdf',
      'name': 'antigo.pdf',
      'page_count': 50,
      'last_page': 12,
      'last_opened_at': DateTime(2026, 1, 1).millisecondsSinceEpoch,
    });
    await legacy.insert('pdfs', {
      'path': '/tmp/legado.pdf',
      'name': 'legado.pdf',
      'file_size': 99,
      'added_at': DateTime(2025, 1, 1).millisecondsSinceEpoch,
    });
    await legacy.close();

    final migrated = newRepository();
    repository = migrated;
    final documents = await migrated.loadAll();
    expect(documents, hasLength(1));
    expect(documents.single.path, '/tmp/legado.pdf');
    expect(documents.single.isFavorite, isFalse);
    expect(documents.single.fileSize, 99);

    // A coluna foi adicionada via ALTER TABLE e pode ser atualizada.
    await migrated.setFavorite(documents.single.id, favorite: true);
    expect((await migrated.loadFavorites()).single.name, 'legado.pdf');

    // O histórico existente também foi preservado e continua acessível.
    final history = SqliteReadingHistoryRepository(
      baseDirectory: tempDir.path,
      databaseFactory: databaseFactoryFfiNoIsolate,
    );
    addTearDown(history.close);
    final entries = await history.loadAll();
    expect(entries, hasLength(1));
    expect(entries.single.path, '/tmp/antigo.pdf');
    expect(entries.single.lastPage, 12);
  });

  test('cria banco novo com histórico e biblioteca no mesmo arquivo', () async {
    await repository.upsert(
      path: '${tempDir.path}/livro.pdf',
      name: 'livro.pdf',
    );

    final history = SqliteReadingHistoryRepository(
      baseDirectory: tempDir.path,
      databaseFactory: databaseFactoryFfiNoIsolate,
    );
    addTearDown(history.close);
    await history.save(
      ReadingHistoryEntry(
        path: '${tempDir.path}/livro.pdf',
        name: 'livro.pdf',
        pageCount: 10,
        lastPage: 4,
        lastOpenedAt: DateTime(2026, 12, 18),
      ),
      maxEntries: 20,
    );

    expect((await history.loadAll()).single.lastPage, 4);
    final document = (await repository.loadAll()).single;
    expect(document.name, 'livro.pdf');
    expect(document.isFavorite, isFalse);
  });
}
