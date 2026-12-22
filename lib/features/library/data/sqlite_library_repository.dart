import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/app_database_schema.dart';
import '../domain/library_document.dart';
import '../domain/library_repository.dart';

/// Documentos da biblioteca persistidos em SQLite na tabela `pdfs`.
class SqliteLibraryRepository implements LibraryRepository {
  SqliteLibraryRepository({this._baseDirectory, this._databaseFactory});

  static const String table = pdfsTable;
  static const int schemaVersion = appDatabaseSchemaVersion;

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
      onCreate: (db, version) => createAppDatabaseSchema(db),
      onUpgrade: upgradeAppDatabaseSchema,
    );
  }

  @override
  Future<List<LibraryDocument>> loadAll() async {
    final db = await _db();
    final rows = await db.query(table, orderBy: 'name COLLATE NOCASE ASC');
    return rows.map(_fromRow).toList(growable: false);
  }

  @override
  Future<List<LibraryDocument>> loadFavorites() async {
    final db = await _db();
    final rows = await db.query(
      table,
      where: 'is_favorite = 1',
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map(_fromRow).toList(growable: false);
  }

  @override
  Future<LibraryDocument> upsert({
    required String path,
    required String name,
    int? fileSize,
    DateTime? modifiedAt,
    String? contentHash,
    DateTime? addedAt,
  }) async {
    final db = await _db();
    return db.transaction((txn) async {
      final existing = await txn.query(
        table,
        where: 'path = ?',
        whereArgs: [path],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        final id = (existing.first['id']! as num).toInt();
        await txn.update(
          table,
          {
            'name': name,
            'file_size': fileSize,
            'modified_at': modifiedAt?.millisecondsSinceEpoch,
            'content_hash': ?contentHash,
          },
          where: 'id = ?',
          whereArgs: [id],
        );
        final updated = await txn.query(
          table,
          where: 'id = ?',
          whereArgs: [id],
          limit: 1,
        );
        return _fromRow(updated.single);
      }

      final row = <String, Object?>{
        'path': path,
        'name': name,
        'file_size': fileSize,
        'modified_at': modifiedAt?.millisecondsSinceEpoch,
        'content_hash': contentHash,
        'is_favorite': 0,
        'added_at': (addedAt ?? DateTime.now()).millisecondsSinceEpoch,
      };
      final id = await txn.insert(table, row);
      return _fromRow({...row, 'id': id});
    });
  }

  @override
  Future<void> setFavorite(int id, {required bool favorite}) async {
    final db = await _db();
    await db.update(
      table,
      {'is_favorite': favorite ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> delete(int id) async {
    final db = await _db();
    await db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> close() async {
    final future = _databaseFuture;
    _databaseFuture = null;
    if (future == null) return;
    final db = await future;
    await db.close();
  }

  static LibraryDocument _fromRow(Map<String, Object?> row) {
    final fileSize = row['file_size'];
    final modifiedAt = row['modified_at'];
    return LibraryDocument(
      id: (row['id']! as num).toInt(),
      path: row['path']! as String,
      name: row['name']! as String,
      fileSize: fileSize is num ? fileSize.toInt() : null,
      modifiedAt: modifiedAt is num
          ? DateTime.fromMillisecondsSinceEpoch(modifiedAt.toInt())
          : null,
      contentHash: row['content_hash'] as String?,
      isFavorite: (row['is_favorite'] as num?)?.toInt() == 1,
      addedAt: DateTime.fromMillisecondsSinceEpoch(
        (row['added_at'] as num?)?.toInt() ?? 0,
      ),
    );
  }
}
