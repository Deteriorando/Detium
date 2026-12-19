import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/app_settings.dart';
import '../domain/settings_repository.dart';

/// Nome da pasta (dentro do suporte do app) que guarda as preferências.
const String settingsFolder = 'settings';

/// Nome do arquivo JSON das preferências.
const String settingsFileName = 'settings.json';

/// Persiste as preferências em `<suporte do app>/settings/settings.json`.
class JsonSettingsRepository implements SettingsRepository {
  JsonSettingsRepository({this._baseDirectory});

  static const int schemaVersion = 1;

  final String? _baseDirectory;

  Future<File> _file() async {
    final root =
        _baseDirectory ?? (await getApplicationSupportDirectory()).path;
    return File(p.join(root, settingsFolder, settingsFileName));
  }

  @override
  Future<AppSettings?> load() async {
    final file = await _file();
    if (!await file.exists()) return null;

    try {
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final map = Map<String, dynamic>.from(decoded);
      final settings = map['settings'];
      if (settings is Map) {
        return AppSettings.fromJson(Map<String, dynamic>.from(settings));
      }
      // Aceita também o formato plano, útil para migrações futuras.
      return AppSettings.fromJson(map);
    } catch (error) {
      debugPrint('Falha ao ler arquivo de configurações: $error');
      return null;
    }
  }

  @override
  Future<void> save(AppSettings settings) async {
    final file = await _file();
    await file.parent.create(recursive: true);
    final payload = <String, Object?>{
      'version': schemaVersion,
      'settings': settings.toJson(),
    };
    final encoded = const JsonEncoder.withIndent('  ').convert(payload);
    await file.writeAsString(encoded, flush: true);
  }

  @override
  Future<void> close() async {}
}
