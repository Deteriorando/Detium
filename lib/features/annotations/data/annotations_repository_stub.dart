import '../domain/annotations_repository.dart';
import 'in_memory_annotations_repository.dart';

/// Na web não há caminho local estável: mantém as anotações em memória.
AnnotationsRepository createAnnotationsRepository() {
  return InMemoryAnnotationsRepository();
}
