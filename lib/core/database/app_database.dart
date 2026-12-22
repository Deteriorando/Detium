import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../mobile/platform/mobile_database_factory.dart';
import '../platform/app_platform.dart';

/// Nome da pasta (dentro do diretório de suporte do app) que guarda o banco.
const String appDatabaseFolder = 'database';

/// Nome do arquivo SQLite principal do aplicativo.
const String appDatabaseFileName = 'detium.db';

/// Resolve a fábrica de banco adequada à plataforma atual.
///
/// `sqflite` no Android/iOS; `sqflite_common_ffi` no desktop. Uma fábrica
/// injetada (testes) sempre tem prioridade.
DatabaseFactory resolveAppDatabaseFactory({DatabaseFactory? databaseFactory}) {
  if (databaseFactory != null) return databaseFactory;
  if (isMobilePlatform) return createMobileDatabaseFactory();
  sqfliteFfiInit();
  return databaseFactoryFfi;
}

/// Abre (criando se necessário) o banco SQLite do app.
///
/// O arquivo fica em uma pasta própria: `<suporte do app>/database/detium.db`.
/// Por padrão a fábrica FFI executa as consultas em um isolate separado, para
/// não bloquear a thread de UI. [baseDirectory] e [databaseFactory] existem
/// para testes.
Future<Database> openAppDatabase({
  required int version,
  required FutureOr<void> Function(Database db, int version) onCreate,
  FutureOr<void> Function(Database db, int oldVersion, int newVersion)?
  onUpgrade,
  String? baseDirectory,
  DatabaseFactory? databaseFactory,
}) async {
  final factory = resolveAppDatabaseFactory(databaseFactory: databaseFactory);

  final root = baseDirectory ?? (await getApplicationSupportDirectory()).path;
  final folder = Directory(p.join(root, appDatabaseFolder));
  await folder.create(recursive: true);

  final databasePath = p.join(folder.path, appDatabaseFileName);
  return factory.openDatabase(
    databasePath,
    options: OpenDatabaseOptions(
      version: version,
      onCreate: onCreate,
      onUpgrade: onUpgrade,
    ),
  );
}
