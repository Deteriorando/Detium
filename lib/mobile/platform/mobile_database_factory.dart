import 'package:sqflite/sqflite.dart' as sqflite;

/// Fábrica nativa do SQLite usada no Android e no iOS.
///
/// No desktop o app continua usando `sqflite_common_ffi`; no celular a
/// implementação nativa do plugin `sqflite` evita depender de uma biblioteca
/// SQLite empacotada separadamente.
sqflite.DatabaseFactory createMobileDatabaseFactory() {
  return sqflite.databaseFactorySqflitePlugin;
}
