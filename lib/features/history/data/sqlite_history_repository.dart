import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../core/database/app_database.dart';
import '../domain/reading_history_entry.dart';
import '../domain/reading_history_repository.dart';

/// Histórico persistido em SQLite (`<suporte do app>/database/detium.db`).
class SqliteReadingHistoryRepository implements ReadingHistoryRepository {
  SqliteReadingHistoryRepository({this._baseDirectory, this._databaseFactory});

  static const String table = 'reading_history';
  static const int schemaVersion = 1;

  final String? _baseDirectory;
  final DatabaseFactory? _databaseFactory;
  Future<Database>? _databaseFuture;

  Future<Database> _db() async {
    try {
      return await (_databaseFuture ??= _open());
    } catch (_) {
      _databaseFuture = null;
      rethrow;
    }
  }

  Future<Database> _open() {
    return openAppDatabase(
      baseDirectory: _baseDirectory,
      databaseFactory: _databaseFactory,
      version: schemaVersion,
      onCreate: (db, version) async {
        await db.execute('''
CREATE TABLE $table (
  path TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  page_count INTEGER NOT NULL DEFAULT 0,
  last_page INTEGER NOT NULL DEFAULT 1,
  last_opened_at INTEGER NOT NULL
)
''');
        await db.execute(
          'CREATE INDEX idx_${table}_last_opened_at '
          'ON $table(last_opened_at DESC)',
        );
      },
    );
  }

  @override
  Future<List<ReadingHistoryEntry>> loadAll() async {
    final db = await _db();
    final rows = await db.query(table, orderBy: 'last_opened_at DESC');
    return rows.map(_fromRow).toList(growable: false);
  }

  @override
  Future<void> save(
    ReadingHistoryEntry entry, {
    required int maxEntries,
  }) async {
    final db = await _db();
    await db.transaction((txn) async {
      await txn.insert(
        table,
        _toRow(entry),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.rawDelete(
        'DELETE FROM $table WHERE path NOT IN ('
        'SELECT path FROM $table ORDER BY last_opened_at DESC LIMIT ?)',
        [maxEntries],
      );
    });
  }

  @override
  Future<void> delete(String path) async {
    final db = await _db();
    await db.delete(table, where: 'path = ?', whereArgs: [path]);
  }

  @override
  Future<void> close() async {
    final future = _databaseFuture;
    _databaseFuture = null;
    if (future == null) return;
    final db = await future;
    await db.close();
  }

  static Map<String, Object?> _toRow(ReadingHistoryEntry entry) => {
    'path': entry.path,
    'name': entry.name,
    'page_count': entry.pageCount,
    'last_page': entry.lastPage,
    'last_opened_at': entry.lastOpenedAt.millisecondsSinceEpoch,
  };

  static ReadingHistoryEntry _fromRow(Map<String, Object?> row) {
    return ReadingHistoryEntry(
      path: row['path']! as String,
      name: row['name']! as String,
      pageCount: (row['page_count'] as num?)?.toInt() ?? 0,
      lastPage: (row['last_page'] as num?)?.toInt() ?? 1,
      lastOpenedAt: DateTime.fromMillisecondsSinceEpoch(
        (row['last_opened_at']! as num).toInt(),
      ),
    );
  }
}
