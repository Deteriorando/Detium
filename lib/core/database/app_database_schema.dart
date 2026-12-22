import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Versão atual do schema compartilhado do banco SQLite do Detium.
///
/// O arquivo `detium.db` é compartilhado por todas as features que persistem
/// dados relacionais (hoje `history` e `library`). As migrações são
/// incrementais e nunca recriam tabelas nem removem dados existentes.
const int appDatabaseSchemaVersion = 2;

/// Nome da tabela de histórico de leitura.
const String readingHistoryTable = 'reading_history';

/// Nome da tabela de documentos da biblioteca.
const String pdfsTable = 'pdfs';

/// Cria todas as tabelas na versão mais recente do banco.
Future<void> createAppDatabaseSchema(Database db) async {
  await db.execute('''
CREATE TABLE IF NOT EXISTS $readingHistoryTable (
  path TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  page_count INTEGER NOT NULL DEFAULT 0,
  last_page INTEGER NOT NULL DEFAULT 1,
  last_opened_at INTEGER NOT NULL
)
''');
  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_${readingHistoryTable}_last_opened_at '
    'ON $readingHistoryTable(last_opened_at DESC)',
  );
  await _createPdfsTable(db);
}

Future<void> _createPdfsTable(Database db) async {
  await db.execute('''
CREATE TABLE IF NOT EXISTS $pdfsTable (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  path TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  file_size INTEGER,
  modified_at INTEGER,
  content_hash TEXT,
  is_favorite INTEGER NOT NULL DEFAULT 0,
  added_at INTEGER NOT NULL
)
''');
  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_${pdfsTable}_is_favorite '
    'ON $pdfsTable(is_favorite)',
  );
}

/// Migra o schema existente sem recriar tabelas nem apagar registros.
Future<void> upgradeAppDatabaseSchema(
  Database db,
  int oldVersion,
  int newVersion,
) async {
  if (oldVersion < 2) {
    // Bancos v1 só tinham `reading_history`. Se por algum motivo já existir
    // uma tabela `pdfs` anterior sem a coluna de favorito, apenas adicionamos
    // a coluna incrementalmente, preservando os documentos já cadastrados.
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
      [pdfsTable],
    );
    if (tables.isEmpty) {
      await _createPdfsTable(db);
      return;
    }
    final columns = await _tableColumns(db, pdfsTable);
    Future<void> addColumn(String name, String definition) async {
      if (columns.contains(name)) return;
      await db.execute('ALTER TABLE $pdfsTable ADD COLUMN $name $definition');
    }

    await addColumn('file_size', 'INTEGER');
    await addColumn('modified_at', 'INTEGER');
    await addColumn('content_hash', 'TEXT');
    await addColumn('is_favorite', 'INTEGER NOT NULL DEFAULT 0');
    await addColumn('added_at', 'INTEGER NOT NULL DEFAULT 0');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_${pdfsTable}_is_favorite '
      'ON $pdfsTable(is_favorite)',
    );
  }
}

Future<Set<String>> _tableColumns(Database db, String table) async {
  final rows = await db.rawQuery('PRAGMA table_info($table)');
  return {
    for (final row in rows)
      if (row['name'] is String) row['name']! as String,
  };
}
