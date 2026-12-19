import '../domain/annotations_repository.dart';
import 'json_annotations_repository.dart';

/// Cria o repositório de anotações em JSON no suporte do app (desktop/mobile).
AnnotationsRepository createAnnotationsRepository() {
  return JsonAnnotationsRepository();
}
