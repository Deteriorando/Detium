import '../domain/annotation.dart';
import '../domain/annotations_repository.dart';

/// Repositório em memória (usado na web e em testes).
///
/// Mantém a mesma semântica do repositório JSON sem tocar no disco.
class InMemoryAnnotationsRepository implements AnnotationsRepository {
  InMemoryAnnotationsRepository({List<Annotation> initial = const []})
    : _annotations = List<Annotation>.of(initial);

  List<Annotation> _annotations;

  @override
  Future<List<Annotation>> loadAll() async {
    return List<Annotation>.of(_annotations);
  }

  @override
  Future<void> saveAll(List<Annotation> annotations) async {
    _annotations = List<Annotation>.of(annotations);
  }

  @override
  Future<void> close() async {}
}
