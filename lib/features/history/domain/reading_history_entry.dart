/// Um livro (PDF) acessado pelo Detium e o ponto onde a leitura parou.
class ReadingHistoryEntry {
  const ReadingHistoryEntry({
    required this.path,
    required this.name,
    required this.pageCount,
    required this.lastPage,
    required this.lastOpenedAt,
  });

  /// Caminho local do arquivo (no desktop é estável entre execuções).
  final String path;

  /// Nome exibido do arquivo (ex.: `livro.pdf`).
  final String name;

  /// Total de páginas do documento (0 enquanto desconhecido).
  final int pageCount;

  /// Última página lida.
  final int lastPage;

  /// Momento do último acesso ao documento.
  final DateTime lastOpenedAt;

  /// Página segura para retomar a leitura (sempre entre 1 e [pageCount]).
  int get resumePage {
    if (pageCount <= 0) return 1;
    return lastPage.clamp(1, pageCount);
  }

  ReadingHistoryEntry copyWith({
    String? path,
    String? name,
    int? pageCount,
    int? lastPage,
    DateTime? lastOpenedAt,
  }) {
    return ReadingHistoryEntry(
      path: path ?? this.path,
      name: name ?? this.name,
      pageCount: pageCount ?? this.pageCount,
      lastPage: lastPage ?? this.lastPage,
      lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ReadingHistoryEntry &&
            other.path == path &&
            other.name == name &&
            other.pageCount == pageCount &&
            other.lastPage == lastPage &&
            other.lastOpenedAt == lastOpenedAt;
  }

  @override
  int get hashCode =>
      Object.hash(path, name, pageCount, lastPage, lastOpenedAt);

  @override
  String toString() =>
      'ReadingHistoryEntry(path: $path, name: $name, '
      'pageCount: $pageCount, lastPage: $lastPage, '
      'lastOpenedAt: $lastOpenedAt)';
}
