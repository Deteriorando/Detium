import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:detium/features/settings/data/json_settings_repository.dart';
import 'package:detium/features/settings/domain/app_settings.dart';

void main() {
  test('retorna nulo quando o arquivo ainda não existe', () async {
    final dir = await Directory.systemTemp.createTemp('detium_settings_json_');
    addTearDown(() => dir.delete(recursive: true));

    final repository = JsonSettingsRepository(baseDirectory: dir.path);
    expect(await repository.load(), isNull);
  });

  test('grava JSON legível em <base>/settings/settings.json', () async {
    final dir = await Directory.systemTemp.createTemp('detium_settings_json_');
    addTearDown(() => dir.delete(recursive: true));

    final repository = JsonSettingsRepository(baseDirectory: dir.path);
    await repository.save(
      const AppSettings(
        themeMode: AppThemeMode.dark,
        accentColor: AppAccentColor.teal,
        viewerStartWithSelection: true,
        viewerOpenAnnotationsOnStart: true,
        viewerHighlightColor: ViewerHighlightColor.pink,
      ),
    );

    final file = File('${dir.path}/settings/settings.json');
    expect(await file.exists(), isTrue);
    final raw = await file.readAsString();
    final decoded = jsonDecode(raw) as Map<String, dynamic>;

    expect(decoded['version'], JsonSettingsRepository.schemaVersion);
    expect(decoded['settings'], isA<Map<String, dynamic>>());
    expect((decoded['settings'] as Map)['themeMode'], 'dark');
    expect(raw, contains('\n  '));
  });

  test('persiste entre instâncias do repositório', () async {
    final dir = await Directory.systemTemp.createTemp('detium_settings_json_');
    addTearDown(() => dir.delete(recursive: true));
    const settings = AppSettings(
      themeMode: AppThemeMode.system,
      accentColor: AppAccentColor.orange,
      viewerHighlightColor: ViewerHighlightColor.green,
    );

    await JsonSettingsRepository(baseDirectory: dir.path).save(settings);
    final loaded = await JsonSettingsRepository(baseDirectory: dir.path).load();

    expect(loaded, settings);
  });

  test('arquivo vazio ou JSON corrompido não derruba o app', () async {
    final dir = await Directory.systemTemp.createTemp('detium_settings_json_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/settings/settings.json');
    await file.parent.create(recursive: true);

    final repository = JsonSettingsRepository(baseDirectory: dir.path);
    await file.writeAsString('   ');
    expect(await repository.load(), isNull);

    await file.writeAsString('{ não é json');
    expect(await repository.load(), isNull);
  });

  test('aceita formato plano e ignora campos inválidos', () async {
    final dir = await Directory.systemTemp.createTemp('detium_settings_json_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/settings/settings.json');
    await file.parent.create(recursive: true);
    await file.writeAsString(
      jsonEncode({'themeMode': 'dark', 'accentColor': 'invalida'}),
    );

    final loaded = await JsonSettingsRepository(baseDirectory: dir.path).load();

    expect(loaded?.themeMode, AppThemeMode.dark);
    expect(loaded?.accentColor, AppAccentColor.blue);
  });
}
