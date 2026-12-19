import '../domain/annotations_repository.dart';
import 'annotations_repository_stub.dart'
    if (dart.library.io) 'annotations_repository_io.dart'
    as platform;

/// Cria o repositório de anotações conforme a plataforma.
AnnotationsRepository createAnnotationsRepository() {
  return platform.createAnnotationsRepository();
}
