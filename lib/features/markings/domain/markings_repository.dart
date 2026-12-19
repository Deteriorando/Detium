import 'marking.dart';

/// Contrato de persistência das marcações.
///
/// A implementação de produção grava JSON no diretório de suporte do app; não
/// existe repositório de produção em memória.
abstract interface class MarkingsRepository {
  /// Lê todas as marcações salvas.
  Future<List<Marking>> loadAll();

  /// Substitui todo o conteúdo persistido pela lista informada.
  Future<void> saveAll(List<Marking> markings);

  /// Libera recursos da implementação.
  Future<void> close();
}
