import 'annotation.dart';

/// Contrato de persistência das anotações do usuário.
///
/// No desktop/mobile a implementação grava um único arquivo JSON; nos
/// testes existe uma implementação em memória com a mesma semântica.
abstract interface class AnnotationsRepository {
  /// Lê todas as anotações salvas.
  Future<List<Annotation>> loadAll();

  /// Substitui o conteúdo persistido pela lista informada.
  Future<void> saveAll(List<Annotation> annotations);

  /// Libera recursos da implementação.
  Future<void> close();
}
