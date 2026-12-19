import 'app_settings.dart';

/// Contrato de persistência das preferências do app.
abstract interface class SettingsRepository {
  /// Lê as preferências salvas; `null` quando ainda não existe arquivo.
  Future<AppSettings?> load();

  /// Substitui as preferências persistidas.
  Future<void> save(AppSettings settings);

  /// Libera recursos da implementação.
  Future<void> close();
}
