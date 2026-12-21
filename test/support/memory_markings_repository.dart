import 'package:detium/features/markings/domain/marking.dart';
import 'package:detium/features/markings/domain/markings_repository.dart';

/// Repositório em memória de marcações para testes de integração do app.
class MemoryMarkingsRepository implements MarkingsRepository {
  List<Marking> _markings = const [];

  @override
  Future<List<Marking>> loadAll() async => List<Marking>.of(_markings);

  @override
  Future<void> saveAll(List<Marking> markings) async {
    _markings = List<Marking>.of(markings);
  }

  @override
  Future<void> close() async {}
}
