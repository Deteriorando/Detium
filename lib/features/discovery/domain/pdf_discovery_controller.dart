import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../library/domain/library_controller.dart';
import 'pdf_discovery.dart';

/// Estado observável de uma pesquisa de PDFs encontrados.
///
/// Os resultados são temporários e ficam separados da biblioteca. Arquivos já
/// cadastrados (por caminho normalizado ou metadados + hash) não aparecem como
/// novos, e a inclusão na biblioteca só acontece por ação explícita.
class PdfDiscoveryController extends ChangeNotifier {
  PdfDiscoveryController({required this._discovery, required this._library});

  final PdfDiscovery _discovery;
  final LibraryController _library;

  final List<DiscoveredPdf> _results = [];
  final List<PdfDiscoveryIssue> _issues = [];
  DiscoveryCancellation? _cancellation;
  int _runId = 0;
  bool _isRunning = false;
  bool _hasSearched = false;
  bool _wasCancelled = false;
  bool _limitReached = false;
  String? _error;
  bool _isDisposed = false;

  List<DiscoveredPdf> get results => List.unmodifiable(_results);
  List<PdfDiscoveryIssue> get issues => List.unmodifiable(_issues);
  bool get isRunning => _isRunning;

  /// Identifica a execução atual; muda a cada [search] ou [clear].
  int get runId => _runId;
  bool get hasSearched => _hasSearched;
  bool get wasCancelled => _wasCancelled;
  bool get limitReached => _limitReached;
  String? get error => _error;

  /// Inicia uma nova pesquisa, substituindo os resultados anteriores.
  Future<void> search(
    List<DiscoveryDirectory> directories, {
    int maxResults = PdfDiscoveryRequest.defaultMaxResults,
  }) async {
    final runId = ++_runId;
    _cancellation?.cancel();
    final cancellation = DiscoveryCancellation();
    _cancellation = cancellation;

    _hasSearched = true;
    _isRunning = true;
    _wasCancelled = false;
    _limitReached = false;
    _error = null;
    _results.clear();
    _issues.clear();
    _notify();

    try {
      final effectiveMaxResults = maxResults
          .clamp(0, PdfDiscoveryRequest.maxAllowedResults)
          .toInt();
      final stream = _discovery.discover(
        PdfDiscoveryRequest(
          directories: directories,
          maxResults: effectiveMaxResults,
          cancellation: cancellation,
        ),
      );
      await for (final event in stream) {
        if (runId != _runId || _isDisposed) return;
        switch (event) {
          case PdfFoundEvent(:final pdf):
            if (cancellation.isCancelled) return;
            final duplicate = await _library.isDuplicate(
              path: pdf.path,
              fileSize: pdf.size,
              modifiedAt: pdf.modifiedAt,
            );
            if (runId != _runId || _isDisposed) return;
            if (cancellation.isCancelled) return;
            if (!duplicate &&
                !_results.any(
                  (item) => item.normalizedPath == pdf.normalizedPath,
                )) {
              _results.add(pdf);
              _notify();
            }
          case PdfDiscoveryIssueEvent(:final issue):
            _issues.add(issue);
            _notify();
          case PdfDiscoveryCompletedEvent(
            :final limitReached,
            :final cancelled,
          ):
            _limitReached = limitReached;
            _wasCancelled = cancelled || _wasCancelled;
            _notify();
        }
      }
    } catch (error) {
      if (runId == _runId && !_isDisposed) {
        debugPrint('Falha ao pesquisar PDFs: $error');
        _error = 'Não foi possível concluir a pesquisa.';
      }
    } finally {
      if (runId == _runId && !_isDisposed) {
        _isRunning = false;
        _notify();
      }
    }
  }

  /// Solicita o cancelamento preservando os resultados já encontrados.
  void cancel() {
    if (!_isRunning) return;
    _cancellation?.cancel();
    _wasCancelled = true;
    _notify();
  }

  /// Adiciona explicitamente um PDF encontrado à biblioteca.
  Future<void> addToLibrary(DiscoveredPdf pdf) async {
    await _library.addDocument(
      path: pdf.path,
      name: pdf.name,
      fileSize: pdf.size,
      modifiedAt: pdf.modifiedAt,
    );
    final before = _results.length;
    _results.removeWhere((item) => item.normalizedPath == pdf.normalizedPath);
    if (_results.length != before) _notify();
  }

  /// Descarta os resultados temporários e os avisos da última pesquisa.
  void clear() {
    _cancellation?.cancel();
    _runId++;
    _isRunning = false;
    _hasSearched = false;
    _wasCancelled = false;
    _limitReached = false;
    _error = null;
    _results.clear();
    _issues.clear();
    _notify();
  }

  void _notify() {
    if (_isDisposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _cancellation?.cancel();
    super.dispose();
  }
}
