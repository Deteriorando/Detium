import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/files/file_path_identity.dart';
import '../../markings/domain/marking.dart';
import 'annotation.dart';
import 'annotations_repository.dart';

/// Estado observável das anotações do usuário.
///
/// A lista em memória é atualizada na hora (painel responsivo) e cada mudança
/// é gravada em sequência no repositório, sem bloquear a interface.
class AnnotationsController extends ChangeNotifier {
  AnnotationsController({required this._repository, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AnnotationsRepository _repository;
  final DateTime Function() _now;
  final List<Annotation> _annotations = [];
  bool _isLoading = true;
  bool _isDisposed = false;
  Future<void> _writes = Future<void>.value();
  Future<void>? _loadFuture;
  int _idSequence = 0;

  /// True enquanto a leitura inicial do repositório não terminou.
  bool get isLoading => _isLoading;

  /// Todas as anotações, mais recentes primeiro.
  List<Annotation> get annotations => List.unmodifiable(_annotations);

  /// Anotações de um documento específico, mais recentes primeiro.
  ///
  /// O caminho é comparado normalizado para que a mesma obra recupere suas
  /// anotações independentemente de separadores ou segmentos relativos.
  List<Annotation> forDocument(String documentPath) {
    final key = normalizeFilePath(documentPath);
    return List.unmodifiable(
      _annotations.where(
        (annotation) => normalizeFilePath(annotation.documentPath) == key,
      ),
    );
  }

  /// Carrega as anotações persistidas preservando as criadas durante a leitura.
  Future<void> load() => _loadFuture ??= _load();

  Future<void> _load() async {
    try {
      final loaded = await _repository.loadAll();
      final merged = <String, Annotation>{
        for (final annotation in loaded) annotation.id: annotation,
        for (final annotation in _annotations) annotation.id: annotation,
      };
      final ordered = merged.values.toList()
        ..sort((a, b) {
          final byDate = b.createdAt.compareTo(a.createdAt);
          if (byDate != 0) return byDate;
          return b.id.compareTo(a.id);
        });
      _annotations
        ..clear()
        ..addAll(ordered);
    } catch (error) {
      debugPrint('Falha ao carregar anotações: $error');
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  /// Cria uma anotação e enfileira a gravação do arquivo JSON.
  Future<Annotation> add({
    required String documentPath,
    required String documentName,
    required String name,
    required String text,
    required int page,
    String description = '',
    MarkingColor color = MarkingColor.yellow,
  }) async {
    final createdAt = _now();
    final trimmedName = name.trim();
    final annotation = Annotation(
      id: '${createdAt.microsecondsSinceEpoch}-${_idSequence++}',
      documentPath: _savedDocumentPath(documentPath),
      documentName: documentName,
      name: trimmedName.isEmpty ? 'Anotação' : trimmedName,
      description: description.trim(),
      color: color,
      text: text.trim(),
      page: page < 1 ? 1 : page,
      createdAt: createdAt,
    );
    _annotations.add(annotation);
    _sort();
    _notify();
    await (_loadFuture ?? Future<void>.value());
    await _persist();
    return annotation;
  }

  /// Atualiza título, descrição e cor de uma anotação existente.
  ///
  /// Devolve a anotação atualizada ou `null` quando o id não existe.
  Future<Annotation?> update(
    String id, {
    required String name,
    required String description,
    required MarkingColor color,
  }) async {
    final index = _annotations.indexWhere((annotation) => annotation.id == id);
    if (index < 0) return null;
    final current = _annotations[index];
    final trimmedName = name.trim();
    final updated = Annotation(
      id: current.id,
      documentPath: current.documentPath,
      documentName: current.documentName,
      name: trimmedName.isEmpty ? current.name : trimmedName,
      description: description.trim(),
      color: color,
      text: current.text,
      page: current.page,
      createdAt: current.createdAt,
    );
    _annotations[index] = updated;
    _notify();
    await (_loadFuture ?? Future<void>.value());
    await _persist();
    return updated;
  }

  /// Remove uma anotação pelo identificador.
  Future<void> remove(String id) async {
    final before = _annotations.length;
    _annotations.removeWhere((a) => a.id == id);
    if (_annotations.length != before) _notify();
    await (_loadFuture ?? Future<void>.value());
    await _persist();
  }

  /// Aguarda todas as gravações enfileiradas.
  Future<void> flush() => _writes;

  /// Aguarda as gravações e fecha o repositório.
  Future<void> close() async {
    await _writes;
    try {
      await _repository.close();
    } catch (error) {
      debugPrint('Falha ao fechar repositório de anotações: $error');
    }
  }

  /// Reaproveita o caminho já salvo para o mesmo documento, evitando variantes
  /// do mesmo arquivo nos registros.
  String _savedDocumentPath(String path) {
    final key = normalizeFilePath(path);
    for (final annotation in _annotations) {
      if (normalizeFilePath(annotation.documentPath) == key) {
        return annotation.documentPath;
      }
    }
    return path;
  }

  void _sort() {
    _annotations.sort((a, b) {
      final byDate = b.createdAt.compareTo(a.createdAt);
      if (byDate != 0) return byDate;
      return b.id.compareTo(a.id);
    });
  }

  Future<void> _persist() {
    final snapshot = List<Annotation>.unmodifiable(_annotations);
    return _enqueue(() => _repository.saveAll(snapshot));
  }

  Future<void> _enqueue(Future<void> Function() action) {
    final next = _writes.then((_) async {
      try {
        await action();
      } catch (error) {
        debugPrint('Falha ao salvar anotações: $error');
      }
    });
    _writes = next;
    return next;
  }

  void _notify() {
    if (_isDisposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    unawaited(close());
    super.dispose();
  }
}
