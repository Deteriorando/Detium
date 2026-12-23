import 'marking.dart';
import 'marking_entry.dart';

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

/// Extensão opcional para repositórios que preservam registros brutos.
///
/// Permite que a remoção individual/em lote atue sobre registros antigos ou
/// problemáticos sem depender da reconstrução de [Marking] para pintura.
abstract interface class MarkingsRawRepository implements MarkingsRepository {
  /// Lê todos os registros como estavam persistidos.
  Future<List<MarkingEntry>> loadEntries();

  /// Substitui o conteúdo persistido mantendo os registros informados.
  Future<void> saveEntries(List<MarkingEntry> entries);
}
