import 'dart:async';

import 'package:flutter/foundation.dart';

import 'marking.dart';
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
  final List<Marking> _markings = [];
  bool _isLoading = true;
  bool _isDisposed = false;
  Future<void> _writes = Future<void>.value();
  Future<void>? _loadFuture;
  int _idSequence = 0;

  /// True enquanto a leitura inicial do repositório não terminou.
  bool get isLoading => _isLoading;

  /// Todas as marcações, mais recentes primeiro.
  List<Marking> get markings => List.unmodifiable(_markings);

  /// Marcações de um documento específico, mais recentes primeiro.
  List<Marking> forDocument(String documentPath) {
    return List.unmodifiable(
      _markings.where((marking) => marking.documentPath == documentPath),
    );
  }

  /// Marcações vinculadas a uma anotação.
  List<Marking> forAnnotation(String annotationId) {
    return List.unmodifiable(
      _markings.where((marking) => marking.annotationId == annotationId),
    );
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
      final loaded = await _repository.loadAll();
      final merged = <String, Marking>{
        for (final marking in loaded) marking.id: marking,
        for (final marking in _markings) marking.id: marking,
      };
      final ordered = merged.values.toList()..sort(_compare);
      _markings
        ..clear()
        ..addAll(ordered);
    } catch (error) {
      debugPrint('Falha ao carregar marcações: $error');
    } finally {
      _isLoading = false;
      _notify();
    }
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
      documentPath: documentPath,
      documentName: documentName,
      mode: mode,
      annotationId: annotationId,
      text: text.trim(),
      page: page < 1 ? 1 : page,
      color: color,
      spans: List<MarkingSpan>.unmodifiable(spans),
      createdAt: createdAt,
    );
    _markings.add(marking);
    _sort();
    _notify();
    await (_loadFuture ?? Future<void>.value());
    await _persist();
    return marking;
  }

  /// Remove uma marcação pelo identificador.
  Future<void> remove(String id) async {
    final before = _markings.length;
    _markings.removeWhere((marking) => marking.id == id);
    if (_markings.length != before) _notify();
    await (_loadFuture ?? Future<void>.value());
    await _persist();
  }

  /// Remove todas as marcações vinculadas a uma anotação.
  ///
  /// Usado quando a anotação é excluída pelo painel, evitando marcações órfãs.
  Future<void> removeByAnnotationId(String annotationId) async {
    final before = _markings.length;
    _markings.removeWhere((marking) => marking.annotationId == annotationId);
    if (_markings.length != before) _notify();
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

  int _compare(Marking a, Marking b) {
    final byDate = b.createdAt.compareTo(a.createdAt);
    if (byDate != 0) return byDate;
    return b.id.compareTo(a.id);
  }

  void _sort() => _markings.sort(_compare);

  Future<void> _persist() {
    final snapshot = List<Marking>.unmodifiable(_markings);
    return _enqueue(() => _repository.saveAll(snapshot));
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
