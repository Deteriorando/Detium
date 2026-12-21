import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/storage/atomic_file.dart';
import '../domain/annotation.dart';
import '../domain/annotations_repository.dart';

/// Nome da pasta (dentro do suporte do app) que guarda as anotações.
const String annotationsFolder = 'annotations';

/// Nome do arquivo JSON das anotações.
const String annotationsFileName = 'annotations.json';

/// Persiste as anotações em `<suporte do app>/annotations/annotations.json`.
class JsonAnnotationsRepository implements AnnotationsRepository {
  JsonAnnotationsRepository({this._baseDirectory});

  static const int schemaVersion = 1;

  final String? _baseDirectory;

  Future<File> _file() async {
    final root =
        _baseDirectory ?? (await getApplicationSupportDirectory()).path;
    return File(p.join(root, annotationsFolder, annotationsFileName));
  }

  @override
  Future<List<Annotation>> loadAll() async {
    final file = await _file();
    if (!await file.exists()) return const <Annotation>[];

    try {
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return const <Annotation>[];

      final decoded = jsonDecode(raw);
      final Object? rawList;
      if (decoded is Map<String, dynamic>) {
        rawList = decoded['annotations'];
      } else if (decoded is List) {
        rawList = decoded;
      } else {
        throw const FormatException('Formato raiz inválido.');
      }
      if (rawList is! List) {
        throw const FormatException('Lista de anotações ausente.');
      }

      final result = <Annotation>[];
      for (final item in rawList) {
        try {
          final map = item is Map<String, dynamic>
              ? item
              : (item is Map ? Map<String, dynamic>.from(item) : null);
          if (map == null) {
            throw const FormatException('Item não é um objeto.');
          }
          result.add(Annotation.fromJson(map));
        } catch (error) {
          debugPrint('Anotação inválida ignorada: $error');
        }
      }
      return result;
    } catch (error) {
      debugPrint('Falha ao ler arquivo de anotações: $error');
      return const <Annotation>[];
    }
  }

  @override
  Future<void> saveAll(List<Annotation> annotations) async {
    final file = await _file();
    final payload = <String, Object?>{
      'version': schemaVersion,
      'annotations': [
        for (final annotation in annotations) annotation.toJson(),
      ],
    };
    final encoded = const JsonEncoder.withIndent('  ').convert(payload);
    await writeFileAtomically(file, encoded);
  }

  @override
  Future<void> close() async {}
}
