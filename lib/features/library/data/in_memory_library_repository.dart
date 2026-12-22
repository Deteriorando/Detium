import '../domain/library_document.dart';
import '../domain/library_repository.dart';

/// Repositório em memória com a mesma semântica do SQLite, usado em testes.
class InMemoryLibraryRepository implements LibraryRepository {
  final Map<int, LibraryDocument> _documents = {};
  int _nextId = 1;

  @override
  Future<List<LibraryDocument>> loadAll() async {
    final list = _documents.values.toList(growable: false)..sort(_byName);
    return list;
  }

  @override
  Future<List<LibraryDocument>> loadFavorites() async {
    final list =
        _documents.values
            .where((document) => document.isFavorite)
            .toList(growable: false)
          ..sort(_byName);
    return list;
  }

  @override
  Future<LibraryDocument> upsert({
    required String path,
    required String name,
    int? fileSize,
    DateTime? modifiedAt,
    String? contentHash,
    DateTime? addedAt,
  }) async {
    final existing = _documents.values.where((d) => d.path == path);
    if (existing.isNotEmpty) {
      final current = existing.first;
      final updated = current.copyWith(
        name: name,
        fileSize: fileSize,
        modifiedAt: modifiedAt,
        contentHash: contentHash,
      );
      _documents[current.id] = updated;
      return updated;
    }
    final id = _nextId++;
    final document = LibraryDocument(
      id: id,
      path: path,
      name: name,
      fileSize: fileSize,
      modifiedAt: modifiedAt,
      contentHash: contentHash,
      isFavorite: false,
      addedAt: addedAt ?? DateTime.now(),
    );
    _documents[id] = document;
    return document;
  }

  @override
  Future<void> setFavorite(int id, {required bool favorite}) async {
    final current = _documents[id];
    if (current == null) return;
    _documents[id] = current.copyWith(isFavorite: favorite);
  }

  @override
  Future<void> delete(int id) async {
    _documents.remove(id);
  }

  @override
  Future<void> close() async {}

  static int _byName(LibraryDocument a, LibraryDocument b) {
    final result = a.name.toLowerCase().compareTo(b.name.toLowerCase());
    if (result != 0) return result;
    return a.path.compareTo(b.path);
  }
}
