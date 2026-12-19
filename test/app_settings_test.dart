import 'package:flutter_test/flutter_test.dart';

import 'package:detium/features/settings/domain/app_settings.dart';

void main() {
  test('padrões do app', () {
    const settings = AppSettings();

    expect(settings.themeMode, AppThemeMode.light);
    expect(settings.accentColor, AppAccentColor.blue);
    expect(settings.viewerStartWithSelection, isFalse);
    expect(settings.viewerOpenAnnotationsOnStart, isFalse);
    expect(settings.viewerHighlightColor, ViewerHighlightColor.yellow);
  });

  test('copyWith preserva campos não informados', () {
    const settings = AppSettings(
      themeMode: AppThemeMode.dark,
      accentColor: AppAccentColor.teal,
      viewerStartWithSelection: true,
      viewerOpenAnnotationsOnStart: true,
      viewerHighlightColor: ViewerHighlightColor.pink,
    );

    expect(
      settings.copyWith(themeMode: AppThemeMode.system).accentColor,
      AppAccentColor.teal,
    );
    expect(
      settings.copyWith(accentColor: AppAccentColor.orange).themeMode,
      AppThemeMode.dark,
    );
    expect(
      settings
          .copyWith(viewerHighlightColor: ViewerHighlightColor.green)
          .viewerStartWithSelection,
      isTrue,
    );
  });

  test('JSON preserva todas as preferências', () {
    const settings = AppSettings(
      themeMode: AppThemeMode.system,
      accentColor: AppAccentColor.purple,
      viewerStartWithSelection: true,
      viewerOpenAnnotationsOnStart: true,
      viewerHighlightColor: ViewerHighlightColor.blue,
    );

    expect(AppSettings.fromJson(settings.toJson()), settings);
    expect(settings.toJson()['themeMode'], 'system');
    expect(settings.toJson()['viewerHighlightColor'], 'blue');
  });

  test('JSON inválido ou ausente cai nos padrões', () {
    final settings = AppSettings.fromJson({
      'themeMode': 'inexistente',
      'accentColor': 42,
      'viewerStartWithSelection': 'sim',
      'viewerOpenAnnotationsOnStart': null,
      'viewerHighlightColor': 'rosa-choque',
    });

    expect(settings, const AppSettings());
  });

  test('rótulos exibidos na interface', () {
    expect(AppThemeMode.system.label, 'Sistema');
    expect(AppThemeMode.dark.label, 'Escuro');
    expect(AppAccentColor.green.label, 'Verde');
    expect(ViewerHighlightColor.pink.label, 'Rosa');
  });
}
