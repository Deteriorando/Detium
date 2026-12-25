import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/storage/atomic_file.dart';
import '../domain/drawing_stroke.dart';
import '../domain/drawings_repository.dart';

/// Persiste os desenhos em `<suporte do app>/drawings/drawings.json`.
class JsonDrawingsRepository implements DrawingsRepository {
  JsonDrawingsRepository({this._baseDirectory});

  final String? _baseDirectory;

  Future<File> _file() async {
    final root =
        _baseDirectory ?? (await getApplicationSupportDirectory()).path;
    return File(p.join(root, 'drawings', 'drawings.json'));
  }

  @override
  Future<List<DrawingStroke>> loadAll() async {
    final file = await _file();
    if (!await file.exists()) return const [];
    final result = <DrawingStroke>[];
    try {
      final decoded = jsonDecode(await file.readAsString()) as Map;
      for (final item in decoded['drawings'] as List) {
        try {
          result.add(
            DrawingStroke.fromJson(Map<String, dynamic>.from(item as Map)),
          );
        } catch (error) {
          debugPrint('Traço inválido ignorado: $error');
        }
      }
    } catch (error) {
      debugPrint('Falha ao ler arquivo de desenhos: $error');
    }
    return result;
  }

  @override
  Future<void> saveAll(List<DrawingStroke> strokes) async {
    await writeFileAtomically(
      await _file(),
      jsonEncode({
        'version': 1,
        'drawings': [for (final stroke in strokes) stroke.toJson()],
      }),
    );
  }
}
