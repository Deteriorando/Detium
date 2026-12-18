import 'dart:async';

import 'package:flutter/foundation.dart';

import 'reading_history_entry.dart';
import 'reading_history_repository.dart';

/// Estado observável do histórico de livros acessados.
///
/// A lista em memória é atualizada na hora (UI responsiva) e as gravações no
/// repositório são encadeadas em segundo plano, sem bloquear a interface.
class ReadingHistory extends ChangeNotifier {
  ReadingHistory({
    required this._repository,
    this.maxEntries = 20,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final ReadingHistoryRepository _repository;
  final DateTime Function() _now;
  final int maxEntries;

  final List<ReadingHistoryEntry> _entries = [];
  bool _isLoading = true;
  bool _isDisposed = false;
  Future<void> _writes = Future<void>.value();

  List<ReadingHistoryEntry> get entries => List.unmodifiable(_entries);
  bool get isLoading => _isLoading;

  /// Carrega os registros persistidos, mais recentes primeiro.
  Future<void> load() async {
    try {
      final loaded = await _repository.loadAll();
      final merged = <String, ReadingHistoryEntry>{
        for (final entry in loaded) entry.path: entry,
        // Um registro criado enquanto o banco carregava não pode ser perdido.
        for (final entry in _entries) entry.path: entry,
      };
      final ordered = merged.values.toList()
        ..sort((a, b) => b.lastOpenedAt.compareTo(a.lastOpenedAt));
      _entries
        ..clear()
        ..addAll(ordered.take(maxEntries));
    } catch (error) {
      debugPrint('Falha ao carregar histórico de leitura: $error');
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  /// Registra a abertura de um documento e o ponto atual de leitura.
  Future<void> recordOpened({
    required String path,
    required String name,
    required int pageCount,
    required int pageNumber,
  }) {
    final safePageCount = pageCount < 0 ? 0 : pageCount;
    final entry = ReadingHistoryEntry(
      path: path,
      name: name,
      pageCount: safePageCount,
      lastPage: _clampPage(pageNumber, safePageCount),
      lastOpenedAt: _now(),
    );

    _entries.removeWhere((e) => e.path == path);
    _entries.insert(0, entry);
    final removed = <ReadingHistoryEntry>[];
    if (_entries.length > maxEntries) {
      removed.addAll(_entries.sublist(maxEntries));
      _entries.removeRange(maxEntries, _entries.length);
    }
    _notify();

    return _enqueue(() async {
      await _repository.save(entry, maxEntries: maxEntries);
      for (final old in removed) {
        await _repository.delete(old.path);
      }
    });
  }

  /// Atualiza a página atual sem mudar a data do último acesso.
  Future<void> updateProgress({
    required String path,
    required int pageNumber,
    required int pageCount,
  }) {
    final index = _entries.indexWhere((e) => e.path == path);
    if (index < 0) return Future<void>.value();

    final current = _entries[index];
    final safePageCount = pageCount > 0 ? pageCount : current.pageCount;
    final safePage = _clampPage(pageNumber, safePageCount);
    
    if (current.lastPage == safePage && current.pageCount == safePageCount) {
      return Future<void>.value();
    }

    final updated = current.copyWith(
      pageCount: safePageCount,
      lastPage: safePage,
    );
    _entries[index] = updated;
    _notify();
    return _enqueue(() => _repository.save(updated, maxEntries: maxEntries));
  }

  /// Remove um livro do histórico.
  Future<void> remove(String path) {
    final before = _entries.length;
    _entries.removeWhere((e) => e.path == path);
    if (_entries.length != before) _notify();
    return _enqueue(() => _repository.delete(path));
  }

  /// Aguarda as gravações pendentes e fecha o repositório.
  Future<void> close() async {
    await _writes;
    try {
      await _repository.close();
    } catch (error) {
      debugPrint('Falha ao fechar banco do histórico: $error');
    }
  }

  static int _clampPage(int pageNumber, int pageCount) {
    if (pageCount > 0) return pageNumber.clamp(1, pageCount);
    return pageNumber < 1 ? 1 : pageNumber;
  }

  Future<void> _enqueue(Future<void> Function() action) {
    final next = _writes.then((_) async {
      try {
        await action();
      } catch (error) {
        debugPrint('Falha ao salvar histórico de leitura: $error');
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
