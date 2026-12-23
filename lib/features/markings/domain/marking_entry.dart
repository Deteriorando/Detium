import 'marking.dart';

/// Registro persistido de marcação, inclusive quando os dados estão
/// incompletos ou inválidos para renderização.
///
/// O [Marking] só existe quando o registro pôde ser reconstruído pelo modelo.
/// Os demais campos continuam acessíveis de forma tolerante para que a
/// interface de gerenciamento possa listar e remover registros antigos.
class MarkingEntry {
  MarkingEntry._({
    required this.key,
    required this.raw,
    required this.json,
    required this.marking,
  });

  /// Identificador único deste registro na lista em memória.
  final String key;

  /// Objeto original lido/gravado no arquivo JSON, preservado para não alterar
  /// dados de outros documentos ao remover uma marcação.
  final Object? raw;

  /// Mapa JSON tolerante do registro, quando o item é um objeto.
  final Map<String, Object?>? json;

  /// Modelo reconstruído; nulo quando o registro é problemático.
  final Marking? marking;

  factory MarkingEntry.fromRaw(int index, Object? raw, {String? key}) {
    Map<String, Object?>? json;
    if (raw is Map) {
      try {
        json = <String, Object?>{
          for (final entry in raw.entries)
            if (entry.key is String) entry.key as String: entry.value,
        };
      } catch (_) {
        json = null;
      }
    }
    Marking? marking;
    if (json != null) {
      try {
        marking = Marking.fromJson(Map<String, dynamic>.from(json));
      } on FormatException {
        marking = null;
      } catch (_) {
        marking = null;
      }
    }
    final id = _string(json?['id']);
    return MarkingEntry._(
      key: key ?? (id == null ? 'raw:$index' : 'id:$id'),
      raw: raw,
      json: json,
      marking: marking,
    );
  }

  factory MarkingEntry.fromMarking(Marking marking, {String? key}) {
    return MarkingEntry._(
      key: key ?? 'id:${marking.id}',
      raw: marking.toJson(),
      json: marking.toJson(),
      marking: marking,
    );
  }

  factory MarkingEntry.invalid({
    required String key,
    required Object? raw,
    Map<String, Object?>? json,
  }) {
    return MarkingEntry._(key: key, raw: raw, json: json, marking: null);
  }

  /// Objeto pronto para gravar no arquivo JSON.
  Object? toRaw() => raw ?? json;

  /// Identificador persistido, quando existir.
  String? get id => marking?.id ?? _string(json?['id']);

  /// Caminho do documento ao qual o registro pertence.
  String? get documentPath =>
      marking?.documentPath ?? _string(json?['documentPath']);

  /// Nome do documento, quando existir.
  String? get documentName =>
      marking?.documentName ?? _string(json?['documentName']);

  /// Modo tolerante: válido pelo modelo ou pelo texto salvo.
  MarkingMode? get mode {
    final parsed = marking?.mode;
    if (parsed != null) return parsed;
    final rawMode = json?['mode'];
    for (final value in MarkingMode.values) {
      if (value.name == rawMode) return value;
    }
    return null;
  }

  /// Cor tolerante (desconhecida cai no amarelo, como no modelo).
  MarkingColor get color =>
      marking?.color ?? MarkingColor.fromJson(json?['color']);

  /// Texto associado, quando existir.
  String? get text {
    final value = marking?.text ?? _string(json?['text']);
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Página principal, quando existir.
  int? get page {
    final value = marking?.page;
    if (value != null) return value;
    final rawPage = json?['page'];
    if (rawPage is num && rawPage.isFinite && rawPage.toInt() >= 1) {
      return rawPage.toInt();
    }
    final spans = json?['spans'];
    if (spans is List) {
      for (final span in spans) {
        if (span is! Map) continue;
        final spanPage = span['page'];
        if (spanPage is num && spanPage.isFinite && spanPage.toInt() >= 1) {
          return spanPage.toInt();
        }
      }
    }
    return null;
  }

  /// Identificador da anotação vinculada, quando existir.
  String? get annotationId =>
      marking?.annotationId ?? _string(json?['annotationId']);

  /// Data de criação, quando puder ser interpretada.
  DateTime? get createdAt {
    final parsed = marking?.createdAt;
    if (parsed != null) return parsed;
    final rawDate = _string(json?['createdAt']);
    return rawDate == null ? null : DateTime.tryParse(rawDate);
  }

  /// True quando o registro não pôde ser reconstruído para pintura.
  bool get isProblematic => marking == null;

  /// Rótulo do tipo exibido no gerenciamento.
  String get typeLabel => switch (mode) {
    MarkingMode.free => 'Livre',
    MarkingMode.annotation => 'Vinculada à anotação',
    null => 'Inválida',
  };

  static String? _string(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : value;
  }
}
