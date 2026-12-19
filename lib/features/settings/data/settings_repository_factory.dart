import '../domain/settings_repository.dart';
import 'json_settings_repository.dart';

/// Cria o repositório de preferências em JSON no suporte do app.
SettingsRepository createSettingsRepository() {
  return JsonSettingsRepository();
}
