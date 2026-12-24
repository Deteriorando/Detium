import '../../markings/domain/marking.dart';

/// Uma anotação de texto salva pelo usuário no leitor.
///
/// Guarda o título, a descrição, a cor da marcação vinculada, o trecho
/// selecionado do PDF, o documento e a página onde a anotação foi criada,
/// além do horário fixo da criação.
class Annotation {
  const Annotation({
    required this.id,
    required this.documentPath,
    required this.documentName,
    required this.name,
    required this.text,
    required this.page,
    required this.createdAt,
    this.description = '',
    this.color = MarkingColor.yellow,
  });

  /// Identificador único gerado na criação.
  final String id;

  /// Chave do documento (caminho local no desktop; identificador de memória
  /// quando não há arquivo local).
  final String documentPath;

  /// Nome exibido do documento (ex.: `livro.pdf`).
  final String documentName;

  /// Título da anotação informado pelo usuário.
  final String name;

  /// Descrição opcional informada pelo usuário.
  final String description;

  /// Cor da marcação vinculada à anotação.
  final MarkingColor color;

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
      'description': description,
      'color': color.name,
      'text': text,
      'page': page,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Reconstrói uma anotação salva em JSON.
  ///
  /// Lança [FormatException] quando campos obrigatórios faltam ou estão em
  /// formato inválido; o repositório ignora o registro problemático. Campos
  /// adicionados depois (`description` e `color`) são opcionais para manter
  /// compatibilidade com arquivos de versões anteriores.
  factory Annotation.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final documentPath = json['documentPath'];
    final documentName = json['documentName'];
    final name = json['name'];
    final text = json['text'];
    final pageRaw = json['page'];
    final createdAtRaw = json['createdAt'];
    final descriptionRaw = json['description'];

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
      description: descriptionRaw is String ? descriptionRaw : '',
      color: MarkingColor.fromJson(json['color']),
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
            other.description == description &&
            other.color == color &&
            other.text == text &&
            other.page == page &&
            other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    documentPath,
    documentName,
    name,
    description,
    color,
    text,
    page,
    createdAt,
  );

  @override
  String toString() {
    return 'Annotation(id: $id, documentPath: $documentPath, '
        'name: $name, page: $page, createdAt: $createdAt)';
  }
}
