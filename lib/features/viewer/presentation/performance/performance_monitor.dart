import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../domain/pdf_engine.dart';
import '../../domain/performance/performance_metric.dart';

/// Coleta as métricas de desempenho do visualizador e notifica o painel.
///
/// O monitor só existe enquanto o modo de depuração está ativo. Ele mede FPS
/// pelos tempos de frame, tempo de carregamento de página pela transição do
/// `visibleRenderState`, memória residente do processo e tamanho do PDF aberto.
class PerformanceMonitor extends ValueNotifier<List<PerformanceMetric>> {
  PerformanceMonitor({
    required this.engine,
    required this.config,
  }) : super(const []) {
    _lastPageNumber = engine.pageNumber;
    _lastDocumentRevision = engine.documentRevision;
    engine.addListener(_onEngineChanged);
    engine.pdfViewerController.visibleRenderState.addListener(
      _onVisibleRenderStateChanged,
    );
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    _startPageLoadMeasurement();
    _timer = Timer.periodic(_safeInterval, (_) => unawaited(_refresh()));
    unawaited(_refresh());
  }

  final PdfEngine engine;
  final PerformanceMetricsConfig config;

  Timer? _timer;
  bool _disposed = false;
  bool _refreshing = false;

  int _frameCount = 0;
  int _frameTotalMicroseconds = 0;
  double _lastFps = 0;

  int? _lastPageLoadMs;
  int _lastPageNumber = 1;
  int _lastDocumentRevision = -1;
  final Stopwatch _pageStopwatch = Stopwatch();
  bool _waitingForPage = false;
  bool _pageSawNotReady = false;

  Duration get _safeInterval {
    final milliseconds = config.refreshInterval.inMilliseconds;
    return Duration(milliseconds: milliseconds < 100 ? 100 : milliseconds);
  }

  /// Atualiza o painel imediatamente (útil para testes e para o primeiro frame).
  Future<void> refreshNow() => _refresh();

  void _startPageLoadMeasurement() {
    _pageStopwatch
      ..reset()
      ..start();
    _waitingForPage = true;
    _pageSawNotReady = false;
    final state = engine.pdfViewerController.visibleRenderState.value;
    if (state != PdfVisibleRenderState.ready &&
        state != PdfVisibleRenderState.failed) {
      _pageSawNotReady = true;
    }
  }

  void _onEngineChanged() {
    final revision = engine.documentRevision;
    final page = engine.pageNumber;
    if (revision == _lastDocumentRevision && page == _lastPageNumber) return;
    _lastDocumentRevision = revision;
    _lastPageNumber = page;
    _startPageLoadMeasurement();
  }

  void _onVisibleRenderStateChanged() {
    if (!_waitingForPage) return;
    final state = engine.pdfViewerController.visibleRenderState.value;
    if (state != PdfVisibleRenderState.ready &&
        state != PdfVisibleRenderState.failed) {
      _pageSawNotReady = true;
      return;
    }
    // A primeira notificação pode ser o estado "ready" da página anterior;
    // só conclui depois de observar a página sair de "ready".
    if (!_pageSawNotReady) return;
    _waitingForPage = false;
    _pageStopwatch.stop();
    _lastPageLoadMs = _pageStopwatch.elapsedMilliseconds;
  }

  void _onTimings(List<FrameTiming> timings) {
    for (final timing in timings) {
      final span = timing.totalSpan.inMicroseconds;
      if (span <= 0) continue;
      _frameTotalMicroseconds += span;
      _frameCount++;
    }
  }

  Future<void> _refresh() async {
    if (_disposed || _refreshing) return;
    _refreshing = true;
    try {
      final fps = _frameCount > 0
          ? 1000000 / (_frameTotalMicroseconds / _frameCount)
          : _lastFps;
      if (_frameCount > 0) _lastFps = fps;
      _frameCount = 0;
      _frameTotalMicroseconds = 0;

      int? storageBytes;
      final path = engine.pdfFile?.path;
      if (path != null) {
        try {
          storageBytes = await File(path).length();
        } catch (error) {
          debugPrint('Falha ao medir o tamanho do PDF: $error');
        }
      }

      if (_disposed) return;
      value = [
        FpsMetric(enabled: config.showFps, fps: fps),
        PageLoadMetric(
          enabled: config.showPageLoad,
          milliseconds: _lastPageLoadMs,
        ),
        MemoryMetric(
          enabled: config.showMemory,
          bytes: ProcessInfo.currentRss,
        ),
        StorageMetric(enabled: config.showStorage, bytes: storageBytes),
      ];
    } finally {
      _refreshing = false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    engine.removeListener(_onEngineChanged);
    engine.pdfViewerController.visibleRenderState.removeListener(
      _onVisibleRenderStateChanged,
    );
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    super.dispose();
  }
}
