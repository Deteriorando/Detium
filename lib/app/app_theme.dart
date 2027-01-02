import 'package:material_ui/material_ui.dart';

import '../features/settings/domain/app_settings.dart';

/// Monta o tema claro/escuro a partir da cor de destaque configurada.
ThemeData buildAppTheme(AppSettings settings, Brightness brightness) {
  final accent = settings.accentColor;
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: Color(accent.argb),
      brightness: brightness,
      // O tonalSpot padrão força croma mínimo e transforma o cinza em ciano.
      dynamicSchemeVariant: accent == AppAccentColor.gray
          ? DynamicSchemeVariant.fidelity
          : DynamicSchemeVariant.tonalSpot,
    ),
  );
}

/// Converte o modo de tema persistido no modo usado pelo [MaterialApp].
ThemeMode appThemeMode(AppSettings settings) {
  return switch (settings.themeMode) {
    AppThemeMode.system => ThemeMode.system,
    AppThemeMode.light => ThemeMode.light,
    AppThemeMode.dark => ThemeMode.dark,
  };
}
