import '../../../core/files/file_path_identity.dart';

/// Diretório configurado pelo usuário para a descoberta de PDFs.
///
/// A ordem das diretorias na configuração define a prioridade da pesquisa.
class DiscoveryDirectory {
  const DiscoveryDirectory({required this.path, this.recursive = false});

  /// Caminho do diretório no sistema de arquivos.
  final String path;

  /// Quando verdadeiro, inclui subdiretórios do diretório configurado.
  final bool recursive;

  /// Chave normalizada para comparar diretórios entre plataformas.
  String get normalizedPath => normalizeFilePath(path);

  DiscoveryDirectory copyWith({String? path, bool? recursive}) {
    return DiscoveryDirectory(
      path: path ?? this.path,
      recursive: recursive ?? this.recursive,
    );
  }

  Map<String, Object?> toJson() => {'path': path, 'recursive': recursive};

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is DiscoveryDirectory &&
            other.path == path &&
            other.recursive == recursive;
  }

  @override
  int get hashCode => Object.hash(path, recursive);

  @override
  String toString() => 'DiscoveryDirectory(path: $path, recursive: $recursive)';
}
