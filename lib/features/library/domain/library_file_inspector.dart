/// Metadados básicos de um arquivo local lidos para a biblioteca/descoberta.
class LibraryFileMetadata {
  const LibraryFileMetadata({required this.size, required this.modifiedAt});

  final int size;
  final DateTime modifiedAt;
}

/// Acesso ao sistema de arquivos usado pela biblioteca.
///
/// Fica atrás de uma interface de domínio para que o `LibraryController` não
/// dependa de `dart:io` e possa ser testado com dublês em memória.
abstract interface class LibraryFileInspector {
  Future<LibraryFileMetadata?> inspect(String path);

  Future<String?> hash(String path);
}
