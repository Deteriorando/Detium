import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/storage/atomic_file.dart';
import '../domain/marking.dart';
import '../domain/markings_repository.dart';

/// Nome da pasta (dentro do suporte do app) que guarda as marcações.
const String markingsFolder = 'markings';

/// Nome do arquivo JSON das marcações.
const String markingsFileName = 'markings.json';

/// Persiste as marcações em `<suporte do app>/markings/markings.json`.
///
/// É a única implementação usada em produção; não há repositório de marcações
/// em memória no app.
class JsonMarkingsRepository implements MarkingsRepository {
  JsonMarkingsRepository({this._baseDirectory});

  static const int schemaVersion = 1;

  final String? _baseDirectory;

  Future<File> _file() async {
    final root =
        _baseDirectory ?? (await getApplicationSupportDirectory()).path;
    return File(p.join(root, markingsFolder, markingsFileName));
  }

  @override
  Future<List<Marking>> loadAll() async {
    final file = await _file();
    if (!await file.exists()) return const <Marking>[];

    try {
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return const <Marking>[];

      final decoded = jsonDecode(raw);
      final Object? rawList;
      if (decoded is Map<String, dynamic>) {
        rawList = decoded['markings'];
      } else if (decoded is List) {
        rawList = decoded;
      } else {
        throw const FormatException('Formato raiz inválido.');
      }
      if (rawList is! List) {
        throw const FormatException('Lista de marcações ausente.');
      }

      final result = <Marking>[];
      for (final item in rawList) {
        try {
          final map = item is Map<String, dynamic>
              ? item
              : (item is Map ? Map<String, dynamic>.from(item) : null);
          if (map == null) {
            throw const FormatException('Item não é um objeto.');
          }
          result.add(Marking.fromJson(map));
        } catch (error) {
          debugPrint('Marcação inválida ignorada: $error');
        }
      }
      return result;
    } catch (error) {
      debugPrint('Falha ao ler arquivo de marcações: $error');
      return const <Marking>[];
    }
  }

  @override
  Future<void> saveAll(List<Marking> markings) async {
    final file = await _file();
    final payload = <String, Object?>{
      'version': schemaVersion,
      'markings': [for (final marking in markings) marking.toJson()],
    };
    final encoded = const JsonEncoder.withIndent('  ').convert(payload);
    await writeFileAtomically(file, encoded);
  }

  @override
  Future<void> close() async {}
}
