import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/files/file_path_identity.dart';
import 'library_document.dart';
import 'library_file_inspector.dart';
import 'library_repository.dart';

/// Estado observável da biblioteca de PDFs do usuário.
///
/// Mantém em memória a lista completa (e filtra favoritos com os mesmos
/// objetos) e serializa as gravações no repositório em segundo plano.
class LibraryController extends ChangeNotifier {
  LibraryController({
    required this._repository,
    required this._inspector,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final LibraryRepository _repository;
  final LibraryFileInspector _inspector;
  final DateTime Function() _now;

  final List<LibraryDocument> _documents = [];
  bool _isLoading = true;
  bool _isDisposed = false;
  Future<void> _writes = Future<void>.value();

  List<LibraryDocument> get documents => List.unmodifiable(_documents);

  /// Documentos com `isFavorite == true`, na mesma ordenação da biblioteca.
  List<LibraryDocument> get favorites => _documents
      .where((document) => document.isFavorite)
      .toList(growable: false);

  bool get isLoading => _isLoading;

  Future<void> load() async {
    try {
      final loaded = await _repository.loadAll();
      final byPath = <String, LibraryDocument>{
        for (final document in loaded) document.normalizedPath: document,
        // Mantém alterações feitas enquanto a leitura inicial acontecia.
        for (final document in _documents) document.normalizedPath: document,
      };
      _documents
        ..clear()
        ..addAll(byPath.values)
        ..sort(_byName);
    } catch (error) {
      debugPrint('Falha ao carregar biblioteca: $error');
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  /// `true` quando [path] (normalizado) já está cadastrado.
  bool containsPath(String path) {
    final key = normalizeFilePath(path);
    return _documents.any((document) => document.normalizedPath == key);
  }

  /// Procura um documento pelo caminho normalizado.
  LibraryDocument? findByPath(String path) {
    final key = normalizeFilePath(path);
    for (final document in _documents) {
      if (document.normalizedPath == key) return document;
    }
    return null;
  }

  /// Cadastra um arquivo manualmente (seletor de arquivos, por exemplo).
  Future<LibraryDocument?> addFromPath({
    required String path,
    String? name,
  }) async {
    final metadata = await _inspector.inspect(path);
    if (metadata == null) return null;
    return addDocument(
      path: path,
      name: name ?? fileNameOfPath(path),
      fileSize: metadata.size,
      modifiedAt: metadata.modifiedAt,
    );
  }

  /// Insere ou atualiza um documento na biblioteca, sem duplicar registros.
  Future<LibraryDocument> addDocument({
    required String path,
    required String name,
    int? fileSize,
    DateTime? modifiedAt,
    String? contentHash,
  }) async {
    final existing = findByPath(path);
    // Preserva o caminho já cadastrado quando a diferença é apenas de caixa
    // ou separador (ex.: Windows), evitando um segundo registro.
    final targetPath = existing?.path ?? path;
    final saved = await _repository.upsert(
      path: targetPath,
      name: name,
      fileSize: fileSize,
      modifiedAt: modifiedAt,
      contentHash: contentHash,
      addedAt: existing?.addedAt ?? _now(),
    );
    _replaceLocal(saved);
    _notify();
    return saved;
  }

  /// Alterna o estado de favorito de um documento, atualizando o mesmo
  /// registro (nunca cria outro registro).
  Future<void> toggleFavorite(int id) {
    final index = _documents.indexWhere((document) => document.id == id);
    if (index < 0) return Future<void>.value();
    final updated = _documents[index].copyWith(
      isFavorite: !_documents[index].isFavorite,
    );
    _documents[index] = updated;
    _notify();
    return _enqueue(
      () => _repository.setFavorite(updated.id, favorite: updated.isFavorite),
    );
  }

  Future<void> setFavorite(int id, {required bool favorite}) {
    final index = _documents.indexWhere((document) => document.id == id);
    if (index < 0) return Future<void>.value();
    if (_documents[index].isFavorite == favorite) return Future<void>.value();
    return toggleFavorite(id);
  }

  Future<void> remove(int id) {
    final before = _documents.length;
    _documents.removeWhere((document) => document.id == id);
    if (_documents.length != before) _notify();
    return _enqueue(() => _repository.delete(id));
  }

  /// Verifica se um PDF encontrado já está na biblioteca.
  ///
  /// A primeira verificação usa o caminho normalizado. Quando não há
  /// correspondência, usa tamanho + data de modificação como indício e só
  /// confirma com o hash do conteúdo (cálculo feito sob demanda).
  Future<bool> isDuplicate({
    required String path,
    int? fileSize,
    DateTime? modifiedAt,
  }) async {
    if (containsPath(path)) return true;
    if (fileSize == null || modifiedAt == null) return false;
    final candidates = _documents
        .where(
          (document) =>
              document.fileSize == fileSize &&
              document.modifiedAt != null &&
              document.modifiedAt!.isAtSameMomentAs(modifiedAt),
        )
        .toList(growable: false);
    if (candidates.isEmpty) return false;

    final candidateHash = await _inspector.hash(path);
    if (candidateHash == null) return false;
    for (final document in candidates) {
      final storedHash =
          document.contentHash ?? await _inspector.hash(document.path);
      if (storedHash != null && storedHash == candidateHash) {
        if (document.contentHash == null) {
          final updated = document.copyWith(contentHash: storedHash);
          final index = _documents.indexWhere((d) => d.id == document.id);
          if (index >= 0) {
            _documents[index] = updated;
            _notify();
          }
          await _repository.upsert(
            path: updated.path,
            name: updated.name,
            fileSize: updated.fileSize,
            modifiedAt: updated.modifiedAt,
            contentHash: storedHash,
            addedAt: updated.addedAt,
          );
        }
        return true;
      }
    }
    return false;
  }

  Future<void> close() async {
    await _writes;
    try {
      await _repository.close();
    } catch (error) {
      debugPrint('Falha ao fechar banco da biblioteca: $error');
    }
  }

  void _replaceLocal(LibraryDocument saved) {
    final key = saved.normalizedPath;
    _documents.removeWhere(
      (document) => document.id == saved.id || document.normalizedPath == key,
    );
    _documents.add(saved);
    _documents.sort(_byName);
  }

  static int _byName(LibraryDocument a, LibraryDocument b) {
    final result = a.name.toLowerCase().compareTo(b.name.toLowerCase());
    if (result != 0) return result;
    return a.path.compareTo(b.path);
  }

  Future<void> _enqueue(Future<void> Function() action) {
    final next = _writes.then((_) async {
      try {
        await action();
      } catch (error) {
        debugPrint('Falha ao salvar biblioteca: $error');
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
