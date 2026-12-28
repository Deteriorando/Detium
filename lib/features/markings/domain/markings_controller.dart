import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/files/file_path_identity.dart';
import 'marking.dart';
import 'marking_entry.dart';
import 'markings_repository.dart';
import 'marking_comparison.dart';
import 'marking_geometry.dart';

/// Estado observável das marcações do usuário.
///
/// A lista em memória existe apenas para alimentar a interface durante a
/// sessão; toda marcação é persistida em JSON. As gravações são encadeadas para
/// evitar escritas simultâneas no mesmo arquivo.
class MarkingsController extends ChangeNotifier {
  MarkingsController({required this._repository, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final MarkingsRepository _repository;
  final DateTime Function() _now;
  final List<MarkingEntry> _entries = [];
  bool _isLoading = true;
  bool _isDisposed = false;
  Future<void> _writes = Future<void>.value();
  Future<void>? _loadFuture;
  int _idSequence = 0;

  /// True enquanto a leitura inicial do repositório não terminou.
  bool get isLoading => _isLoading;

  /// Todas as marcações válidas, mais recentes primeiro.
  List<Marking> get markings => List.unmodifiable([
    for (final entry in _entries)
      if (entry.marking != null) entry.marking!,
  ]);

  /// Todos os registros persistidos, inclusive os problemáticos.
  List<MarkingEntry> get entries => List.unmodifiable(_entries);

  /// Marcações válidas de um documento específico, mais recentes primeiro.
  ///
  /// O caminho é comparado normalizado para recuperar os dados da obra mesmo
  /// quando salvos com separadores ou segmentos relativos diferentes.
  List<Marking> forDocument(String documentPath) {
    return List.unmodifiable([
      for (final entry in _entries)
        if (_matchesDocument(entry.documentPath, documentPath) &&
            entry.marking != null)
          entry.marking!,
    ]);
  }

  /// Registros persistidos de um documento, inclusive os problemáticos.
  ///
  /// A interface de gerenciamento usa esta lista para permitir remover também
  /// registros antigos que não puderam ser reconstruídos para pintura.
  List<MarkingEntry> entriesForDocument(String documentPath) {
    return List.unmodifiable([
      for (final entry in _entries)
        if (_matchesDocument(entry.documentPath, documentPath)) entry,
    ]);
  }

  /// Marcações válidas vinculadas a uma anotação.
  List<Marking> forAnnotation(String annotationId) {
    return List.unmodifiable([
      for (final entry in _entries)
        if (entry.annotationId == annotationId && entry.marking != null)
          entry.marking!,
    ]);
  }

  /// True quando o trecho selecionado já está coberto por uma marcação do
  /// mesmo documento (mesmos caracteres e mesma posição na página).
  bool isAlreadyMarked({
    required String documentPath,
    required String text,
    required List<MarkingSpan> spans,
  }) {
    return isSelectionAlreadyMarked(
      text: text,
      spans: spans,
      existing: forDocument(documentPath),
    );
  }

  /// Devolve a marcação do documento com exatamente os mesmos caracteres e
  /// geometria da seleção, se existir.
  Marking? matchingMarking({
    required String documentPath,
    required String text,
    required List<MarkingSpan> spans,
  }) {
    return findMatchingMarking(
      text: text,
      spans: spans,
      existing: forDocument(documentPath),
    );
  }

  /// Alterna uma marcação livre: remove e devolve `true` quando a seleção
  /// corresponde a uma marcação `free`. Marcações vinculadas a anotações
  /// (`annotation`) não são removidas por aqui — só quando a anotação é
  /// excluída pelo botão do painel.
  Future<bool> removeMatchingFreeMarking({
    required String documentPath,
    required String text,
    required List<MarkingSpan> spans,
  }) async {
    final match = matchingMarking(
      documentPath: documentPath,
      text: text,
      spans: spans,
    );
    if (match == null || match.mode != MarkingMode.free) return false;
    await remove(match.id);
    return true;
  }

  /// Retângulos da seleção que ainda não estão cobertos por marcações do
  /// documento; os quadrados já marcados são ignorados.
  List<MarkingSpan> unmarkedSpans({
    required String documentPath,
    required List<MarkingSpan> spans,
  }) {
    return subtractMarkedAreas(
      selection: spans,
      existing: forDocument(documentPath),
    );
  }

  /// Carrega as marcações persistidas preservando as criadas durante a leitura.
  Future<void> load() => _loadFuture ??= _load();

  Future<void> _load() async {
    try {
      final loaded = await _loadEntries();
      final merged = <String, MarkingEntry>{};
      for (final entry in loaded) {
        merged.putIfAbsent(entry.key, () => entry);
      }
      // Registros criados durante a leitura prevalecem sobre os persistidos.
      for (final entry in _entries) {
        merged[entry.key] = entry;
      }
      final ordered = merged.values.toList()..sort(_compareEntries);
      _entries
        ..clear()
        ..addAll(ordered);
    } catch (error) {
      debugPrint('Falha ao carregar marcações: $error');
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  Future<List<MarkingEntry>> _loadEntries() async {
    final repository = _repository;
    if (repository is MarkingsRawRepository) {
      return repository.loadEntries();
    }
    final loaded = await repository.loadAll();
    final usedKeys = <String>{};
    final result = <MarkingEntry>[];
    for (var index = 0; index < loaded.length; index++) {
      final marking = loaded[index];
      var key = 'id:${marking.id}';
      if (!usedKeys.add(key)) {
        var suffix = index;
        do {
          key = 'id:${marking.id}#$suffix';
          suffix++;
        } while (!usedKeys.add(key));
      }
      result.add(MarkingEntry.fromMarking(marking, key: key));
    }
    return result;
  }

  /// Cria uma marcação e enfileira a gravação do arquivo JSON.
  Future<Marking> add({
    required String documentPath,
    required String documentName,
    required MarkingMode mode,
    String? annotationId,
    required String text,
    required int page,
    required List<MarkingSpan> spans,
    MarkingColor color = MarkingColor.yellow,
  }) async {
    final createdAt = _now();
    final marking = Marking(
      id: '${createdAt.microsecondsSinceEpoch}-${_idSequence++}',
      documentPath: _savedDocumentPath(documentPath),
      documentName: documentName,
      mode: mode,
      annotationId: annotationId,
      text: text.trim(),
      page: page < 1 ? 1 : page,
      color: color,
      spans: List<MarkingSpan>.unmodifiable(spans),
      createdAt: createdAt,
    );
    _entries.add(MarkingEntry.fromMarking(marking));
    _sort();
    _notify();
    await (_loadFuture ?? Future<void>.value());
    await _persist();
    return marking;
  }

  /// Remove uma marcação pelo identificador persistido.
  Future<void> remove(String id) async {
    final removed = _removeWhere((entry) => entry.id == id);
    if (removed) _notify();
    await (_loadFuture ?? Future<void>.value());
    await _persist();
  }

  /// Remove um registro persistido pela chave da entrada.
  ///
  /// Atende inclusive registros problemáticos sem `id` válido.
  Future<bool> removeEntry(String key) async {
    final removed = _removeWhere((entry) => entry.key == key);
    if (removed) _notify();
    await (_loadFuture ?? Future<void>.value());
    await _persist();
    return removed;
  }

  /// Remove do documento atual as marcações livres e os registros
  /// problemáticos. Destaques de anotações e outros documentos são preservados.
  Future<int> removeForDocument(String documentPath) async {
    final before = _entries.length;
    _entries.removeWhere(
      (entry) =>
          _matchesDocument(entry.documentPath, documentPath) &&
          entry.marking?.mode != MarkingMode.annotation,
    );
    final removed = before - _entries.length;
    if (removed > 0) _notify();
    await (_loadFuture ?? Future<void>.value());
    await _persist();
    return removed;
  }

  /// Retira das marcações livres a área coberta por [linked], a marcação de
  /// uma anotação. A livre totalmente coberta é removida; a parcialmente
  /// coberta mantém apenas o que sobrou.
  Future<void> takeOverFreeAreas(Marking linked) async {
    var changed = false;
    for (var index = _entries.length - 1; index >= 0; index--) {
      final free = _entries[index].marking;
      if (free == null ||
          free.mode != MarkingMode.free ||
          !_matchesDocument(free.documentPath, linked.documentPath)) {
        continue;
      }
      final remaining = subtractMarkedAreas(
        selection: free.spans,
        existing: [linked],
      );
      if (listEquals(remaining, free.spans)) continue;
      changed = true;
      if (remaining.isEmpty) {
        _entries.removeAt(index);
        continue;
      }
      _entries[index] = MarkingEntry.fromMarking(
        Marking(
          id: free.id,
          documentPath: free.documentPath,
          documentName: free.documentName,
          mode: free.mode,
          text: free.text,
          page: remaining.first.page,
          color: free.color,
          spans: remaining,
          createdAt: free.createdAt,
        ),
        key: _entries[index].key,
      );
    }
    if (!changed) return;
    _notify();
    await (_loadFuture ?? Future<void>.value());
    await _persist();
  }

  /// Atualiza a cor das marcações vinculadas a uma anotação.
  ///
  /// Mantém a pintura no PDF sincronizada quando a anotação muda de cor.
  Future<void> updateColorForAnnotation(
    String annotationId,
    MarkingColor color,
  ) async {
    var changed = false;
    for (var index = 0; index < _entries.length; index++) {
      final entry = _entries[index];
      final marking = entry.marking;
      if (marking == null ||
          marking.mode != MarkingMode.annotation ||
          marking.annotationId != annotationId ||
          marking.color == color) {
        continue;
      }
      final updated = Marking(
        id: marking.id,
        documentPath: marking.documentPath,
        documentName: marking.documentName,
        mode: marking.mode,
        annotationId: marking.annotationId,
        text: marking.text,
        page: marking.page,
        color: color,
        spans: marking.spans,
        createdAt: marking.createdAt,
      );
      _entries[index] = MarkingEntry.fromMarking(updated, key: entry.key);
      changed = true;
    }
    if (!changed) return;
    _notify();
    await (_loadFuture ?? Future<void>.value());
    await _persist();
  }

  /// Remove todas as marcações vinculadas a uma anotação.
  ///
  /// Usado quando a anotação é excluída pelo painel, evitando marcações órfãs.
  Future<void> removeByAnnotationId(String annotationId) async {
    final removed = _removeWhere((entry) => entry.annotationId == annotationId);
    if (removed) _notify();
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
      debugPrint('Falha ao fechar repositório de marcações: $error');
    }
  }

  bool _removeWhere(bool Function(MarkingEntry entry) test) {
    final before = _entries.length;
    _entries.removeWhere(test);
    return _entries.length != before;
  }

  /// Reaproveita o caminho já salvo para o mesmo documento.
  String _savedDocumentPath(String path) {
    for (final entry in _entries) {
      if (_matchesDocument(entry.documentPath, path)) {
        return entry.documentPath!;
      }
    }
    return path;
  }

  bool _matchesDocument(String? savedPath, String currentPath) {
    return savedPath != null &&
        normalizeFilePath(savedPath) == normalizeFilePath(currentPath);
  }

  int _compareEntries(MarkingEntry a, MarkingEntry b) {
    final dateA = a.createdAt;
    final dateB = b.createdAt;
    if (dateA != null && dateB != null) {
      final byDate = dateB.compareTo(dateA);
      if (byDate != 0) return byDate;
    } else if (dateA != null) {
      return -1;
    } else if (dateB != null) {
      return 1;
    }
    final idA = a.id;
    final idB = b.id;
    if (idA != null && idB != null) {
      final byId = idB.compareTo(idA);
      if (byId != 0) return byId;
    }
    return b.key.compareTo(a.key);
  }

  void _sort() => _entries.sort(_compareEntries);

  Future<void> _persist() {
    final snapshot = List<MarkingEntry>.unmodifiable(_entries);
    final repository = _repository;
    return _enqueue(() {
      if (repository is MarkingsRawRepository) {
        return repository.saveEntries(snapshot);
      }
      return repository.saveAll([
        for (final entry in snapshot)
          if (entry.marking != null) entry.marking!,
      ]);
    });
  }

  Future<void> _enqueue(Future<void> Function() action) {
    final next = _writes.then((_) async {
      try {
        await action();
      } catch (error) {
        debugPrint('Falha ao salvar marcações: $error');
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
