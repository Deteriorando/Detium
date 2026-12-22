import 'library_document.dart';

/// Persistência dos documentos cadastrados na biblioteca (SQLite).
abstract interface class LibraryRepository {
  /// Lista todos os documentos da biblioteca ordenados por nome.
  Future<List<LibraryDocument>> loadAll();

  /// Lista somente os documentos favoritos (`is_favorite = 1`), por nome.
  Future<List<LibraryDocument>> loadFavorites();

  /// Insere um documento ou atualiza os metadados de um caminho existente,
  /// preservando o estado de favorito e a data de entrada no registro já
  /// existente.
  Future<LibraryDocument> upsert({
    required String path,
    required String name,
    int? fileSize,
    DateTime? modifiedAt,
    String? contentHash,
    DateTime? addedAt,
  });

  /// Atualiza somente o campo `is_favorite` do documento com [id].
  Future<void> setFavorite(int id, {required bool favorite});

  /// Remove o documento da biblioteca.
  Future<void> delete(int id);

  Future<void> close();
}
