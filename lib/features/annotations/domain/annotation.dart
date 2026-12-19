/// Uma anotação de texto salva pelo usuário no leitor.
///
/// Guarda o nome escolhido, o trecho selecionado do PDF, o documento e a
/// página onde a anotação foi criada, além do horário fixo da criação.
class Annotation {
  const Annotation({
    required this.id,
    required this.documentPath,
    required this.documentName,
    required this.name,
    required this.text,
    required this.page,
    required this.createdAt,
  });

  /// Identificador único gerado na criação.
  final String id;

  /// Chave do documento (caminho local no desktop; identificador de memória
  /// quando não há arquivo local).
  final String documentPath;

  /// Nome exibido do documento (ex.: `livro.pdf`).
  final String documentName;

  /// Nome da anotação informado pelo usuário.
  final String name;

  /// Texto selecionado no PDF no momento em que a anotação foi criada.
  final String text;

  /// Página do documento onde a anotação foi salva (1-based).
  final int page;

  /// Horário da criação; exibido de forma estática nos cards.
  final DateTime createdAt;

  /// Serializa a anotação para o arquivo JSON.
  Map<String, Object?> toJson() {
    return {
      'id': id,
      'documentPath': documentPath,
      'documentName': documentName,
      'name': name,
      'text': text,
      'page': page,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Reconstrói uma anotação salva em JSON.
  ///
  /// Lança [FormatException] quando campos obrigatórios faltam ou estão em
  /// formato inválido; o repositório ignora o registro problemático.
  factory Annotation.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final documentPath = json['documentPath'];
    final documentName = json['documentName'];
    final name = json['name'];
    final text = json['text'];
    final pageRaw = json['page'];
    final createdAtRaw = json['createdAt'];

    if (id is! String ||
        id.isEmpty ||
        documentPath is! String ||
        documentName is! String ||
        name is! String ||
        name.isEmpty ||
        text is! String ||
        pageRaw is! num ||
        createdAtRaw is! String) {
      throw const FormatException('Campos obrigatórios ausentes ou inválidos.');
    }

    final createdAt = DateTime.tryParse(createdAtRaw);
    if (createdAt == null) {
      throw const FormatException('Data de criação inválida.');
    }

    final page = pageRaw.toInt();
    return Annotation(
      id: id,
      documentPath: documentPath,
      documentName: documentName,
      name: name,
      text: text,
      page: page < 1 ? 1 : page,
      createdAt: createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is Annotation &&
            other.id == id &&
            other.documentPath == documentPath &&
            other.documentName == documentName &&
            other.name == name &&
            other.text == text &&
            other.page == page &&
            other.createdAt == createdAt;
  }

  @override
  int get hashCode =>
      Object.hash(id, documentPath, documentName, name, text, page, createdAt);

  @override
  String toString() {
    return 'Annotation(id: $id, documentPath: $documentPath, '
        'name: $name, page: $page, createdAt: $createdAt)';
  }
}
