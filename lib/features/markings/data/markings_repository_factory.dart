import '../domain/markings_repository.dart';
import 'json_markings_repository.dart';

/// Cria o repositório de marcações em JSON no suporte do app.
MarkingsRepository createMarkingsRepository() {
  return JsonMarkingsRepository();
}
