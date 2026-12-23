import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/storage/atomic_file.dart';
import '../domain/marking.dart';
import '../domain/marking_entry.dart';
import '../domain/markings_repository.dart';

/// Nome da pasta (dentro do suporte do app) que guarda as marcações.
const String markingsFolder = 'markings';

/// Nome do arquivo JSON das marcações.
const String markingsFileName = 'markings.json';

/// Persiste as marcações em `<suporte do app>/markings/markings.json`.
///
/// É a única implementação usada em produção; não há repositório de marcações
/// em memória no app.
class JsonMarkingsRepository implements MarkingsRawRepository {
  JsonMarkingsRepository({this._baseDirectory});

  static const int schemaVersion = 1;

  final String? _baseDirectory;

  Future<File> _file() async {
    final root =
        _baseDirectory ?? (await getApplicationSupportDirectory()).path;
    return File(p.join(root, markingsFolder, markingsFileName));
  }

  Future<List<Object?>> _readRawItems() async {
    final file = await _file();
    if (!await file.exists()) return const <Object?>[];

    try {
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return const <Object?>[];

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
      return List<Object?>.from(rawList);
    } catch (error) {
      debugPrint('Falha ao ler arquivo de marcações: $error');
      return const <Object?>[];
    }
  }

  @override
  Future<List<MarkingEntry>> loadEntries() async {
    final items = await _readRawItems();
    final usedKeys = <String>{};
    final result = <MarkingEntry>[];
    for (var index = 0; index < items.length; index++) {
      final entry = MarkingEntry.fromRaw(index, items[index]);
      var key = entry.key;
      if (!usedKeys.add(key)) {
        var suffix = index;
        do {
          key = '${entry.key}#$suffix';
          suffix++;
        } while (!usedKeys.add(key));
      }
      result.add(
        key == entry.key
            ? entry
            : MarkingEntry.fromRaw(index, items[index], key: key),
      );
    }
    return result;
  }

  @override
  Future<List<Marking>> loadAll() async {
    final entries = await loadEntries();
    final result = <Marking>[];
    for (final entry in entries) {
      final marking = entry.marking;
      if (marking != null) {
        result.add(marking);
      } else {
        debugPrint('Marcação inválida ignorada: ${entry.key}');
      }
    }
    return result;
  }

  @override
  Future<void> saveEntries(List<MarkingEntry> entries) async {
    final file = await _file();
    final payload = <String, Object?>{
      'version': schemaVersion,
      'markings': [for (final entry in entries) entry.toRaw()],
    };
    final encoded = const JsonEncoder.withIndent('  ').convert(payload);
    await writeFileAtomically(file, encoded);
  }

  @override
  Future<void> saveAll(List<Marking> markings) async {
    await saveEntries([
      for (final marking in markings) MarkingEntry.fromMarking(marking),
    ]);
  }

  @override
  Future<void> close() async {}
}
