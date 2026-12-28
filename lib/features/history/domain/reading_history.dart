import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/files/file_path_identity.dart';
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

  /// Procura o registro do documento pelo caminho normalizado.
  ReadingHistoryEntry? findByPath(String path) {
    final key = normalizeFilePath(path);
    for (final entry in _entries) {
      if (normalizeFilePath(entry.path) == key) return entry;
    }
    return null;
  }

  /// Carrega os registros persistidos, mais recentes primeiro.
  Future<void> load() async {
    try {
      final loaded = await _repository.loadAll();
      final merged = <String, ReadingHistoryEntry>{};
      final stalePaths = <String>{};
      for (final entry in loaded) {
        final key = normalizeFilePath(entry.path);
        final existing = merged[key];
        if (existing == null) {
          merged[key] = entry;
        } else if (entry.lastOpenedAt.isAfter(existing.lastOpenedAt)) {
          stalePaths.add(existing.path);
          merged[key] = entry;
        } else {
          stalePaths.add(entry.path);
        }
      }
      // Um registro criado enquanto o banco carregava não pode ser perdido.
      for (final entry in _entries) {
        final key = normalizeFilePath(entry.path);
        final previous = merged[key];
        if (previous != null && previous.path != entry.path) {
          stalePaths.add(previous.path);
        }
        merged[key] = entry;
      }
      final ordered = merged.values.toList()
        ..sort((a, b) => b.lastOpenedAt.compareTo(a.lastOpenedAt));
      _entries
        ..clear()
        ..addAll(ordered.take(maxEntries));
      for (final path in stalePaths) {
        if (ordered.any((entry) => entry.path == path)) continue;
        try {
          await _repository.delete(path);
        } catch (error) {
          debugPrint('Falha ao remover entrada duplicada do histórico: $error');
        }
      }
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
    final key = normalizeFilePath(path);
    final existing = _entries
        .where((entry) => normalizeFilePath(entry.path) == key)
        .toList(growable: false);
    // Mantém o caminho já salvo para o mesmo documento e evita duplicatas.
    final targetPath = existing.isEmpty ? path : existing.first.path;
    final safePageCount = pageCount < 0 ? 0 : pageCount;
    final entry = ReadingHistoryEntry(
      path: targetPath,
      name: name,
      pageCount: safePageCount,
      lastPage: _clampPage(pageNumber, safePageCount),
      lastOpenedAt: _now(),
    );

    final stalePaths = <String>{
      for (final old in existing)
        if (old.path != targetPath) old.path,
    };
    _entries.removeWhere((e) => normalizeFilePath(e.path) == key);
    _entries.insert(0, entry);
    final removed = <ReadingHistoryEntry>[];
    if (_entries.length > maxEntries) {
      removed.addAll(_entries.sublist(maxEntries));
      _entries.removeRange(maxEntries, _entries.length);
    }
    stalePaths.addAll(removed.map((old) => old.path));
    stalePaths.remove(targetPath);
    _notify();

    return _enqueue(() async {
      await _repository.save(entry, maxEntries: maxEntries);
      for (final oldPath in stalePaths) {
        await _repository.delete(oldPath);
      }
    });
  }

  /// Atualiza a página atual sem mudar a data do último acesso.
  Future<void> updateProgress({
    required String path,
    required int pageNumber,
    required int pageCount,
  }) {
    final key = normalizeFilePath(path);
    final index = _entries.indexWhere(
      (entry) => normalizeFilePath(entry.path) == key,
    );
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
    final key = normalizeFilePath(path);
    final removedPaths = [
      for (final entry in _entries)
        if (normalizeFilePath(entry.path) == key) entry.path,
    ];
    _entries.removeWhere((e) => normalizeFilePath(e.path) == key);
    if (removedPaths.isNotEmpty) _notify();
    return _enqueue(() async {
      for (final removedPath in removedPaths) {
        await _repository.delete(removedPath);
      }
    });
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
