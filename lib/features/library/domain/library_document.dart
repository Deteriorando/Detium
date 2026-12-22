import '../../../core/files/file_path_identity.dart';

/// Documento cadastrado na biblioteca do usuário e persistido no SQLite.
class LibraryDocument {
  const LibraryDocument({
    required this.id,
    required this.path,
    required this.name,
    required this.isFavorite,
    required this.addedAt,
    this.fileSize,
    this.modifiedAt,
    this.contentHash,
  });

  /// Identificador estável do registro na tabela `pdfs`.
  final int id;

  /// Caminho local atual do arquivo PDF.
  final String path;

  /// Nome exibido do documento (normalmente o nome do arquivo).
  final String name;

  /// `true` quando o usuário marcou o documento como favorito.
  final bool isFavorite;

  /// Momento em que o documento entrou na biblioteca.
  final DateTime addedAt;

  /// Tamanho do arquivo em bytes, quando conhecido.
  final int? fileSize;

  /// Data de modificação do arquivo, quando conhecida.
  final DateTime? modifiedAt;

  /// Hash SHA-256 do conteúdo, calculado sob demanda para confirmar
  /// duplicidade quando o caminho e os metadados não bastam.
  final String? contentHash;

  /// Chave normalizada usada para comparar caminhos entre plataformas.
  String get normalizedPath => normalizeFilePath(path);

  LibraryDocument copyWith({
    int? id,
    String? path,
    String? name,
    bool? isFavorite,
    DateTime? addedAt,
    int? fileSize,
    DateTime? modifiedAt,
    String? contentHash,
  }) {
    return LibraryDocument(
      id: id ?? this.id,
      path: path ?? this.path,
      name: name ?? this.name,
      isFavorite: isFavorite ?? this.isFavorite,
      addedAt: addedAt ?? this.addedAt,
      fileSize: fileSize ?? this.fileSize,
      modifiedAt: modifiedAt ?? this.modifiedAt,
      contentHash: contentHash ?? this.contentHash,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is LibraryDocument &&
            other.id == id &&
            other.path == path &&
            other.name == name &&
            other.isFavorite == isFavorite &&
            other.addedAt == addedAt &&
            other.fileSize == fileSize &&
            other.modifiedAt == modifiedAt &&
            other.contentHash == contentHash;
  }

  @override
  int get hashCode => Object.hash(
    id,
    path,
    name,
    isFavorite,
    addedAt,
    fileSize,
    modifiedAt,
    contentHash,
  );

  @override
  String toString() =>
      'LibraryDocument(id: $id, path: $path, name: $name, '
      'isFavorite: $isFavorite)';
}
