import '../domain/annotations_repository.dart';
import 'json_annotations_repository.dart';

/// No desktop/mobile grava as anotações em JSON no suporte do app.
AnnotationsRepository createAnnotationsRepository() {
  return JsonAnnotationsRepository();
}
