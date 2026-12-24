import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show Offset, Rect;

import 'package:flutter/foundation.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../core/memory/native_memory_trimmer.dart';
import 'pdf_selection.dart';
import 'pdf_tool.dart';

/// Estado do leitor e ponte com o renderizador (pdfrx/PDFium).
///
/// O nível de zoom exposto aqui é *relativo* ao enquadramento inicial da página:
/// 1.0 = página ajustada à janela. O renderizador trabalha com escala absoluta,
/// então convertemos entre as duas nos dois sentidos.
class PdfEngine with ChangeNotifier {
  File? _pdfFile;
  String? _archiveName;
  String? _loadError;
  int _initialPage = 1;
  bool _isLoading = false;
  final PdfViewerController _pdfViewerController = PdfViewerController();

  PdfTool _tool = PdfTool.pan;
  int _pageNumber = 1;
  int _pageCount = 0;
  double _zoomLevel = 1.0;
  double _baseZoom = 1.0;
  int _loadedRevision = -1;
  int _documentRevision = 0;
  bool _isDisposed = false;
  Timer? _zoomNotifyTimer;

  static const double minZoom = 1.0;
  static const double maxZoom = 3.0;
  static const double zoomStep = 0.25;
  static const Duration zoomNotifyInterval = Duration(milliseconds: 100);

  /// Orçamento de memória para as páginas rasterizadas mantidas em cache.
  static const int imageCacheBudgetBytes = 64 * 1024 * 1024;

  PdfEngine() {
    _pdfViewerController.addListener(_handleControllerChanged);
  }

  File? get pdfFile => _pdfFile;
  String? get archiveName => _archiveName;
  bool get isLoading => _isLoading;
  bool get hasDocument => _pdfFile != null;
  PdfViewerController get pdfViewerController => _pdfViewerController;

  /// Página inicial do documento atual (usada ao retomar pelo histórico).
  int get initialPage => _initialPage;

  /// Mensagem da última falha ao abrir um arquivo, quando houver.
  String? get loadError => _loadError;

  /// True quando o documento já foi carregado pelo renderizador.
  bool get isDocumentReady =>
      hasDocument && _pageCount > 0 && _loadedRevision == _documentRevision;

  /// Incrementa sempre que o documento aberto muda (abrir/fechar).
  /// Usado pelos widgets para saber se precisam reconstruir o viewer.
  int get documentRevision => _documentRevision;

  PdfTool get tool => _tool;
  bool get isSelection => _tool == PdfTool.selection;

  int get pageNumber => _pageNumber;
  int get pageCount => _pageCount;
  double get zoomLevel => _zoomLevel;

  String get pageLabel =>
      _pageCount == 0 ? '– / –' : '$_pageNumber / $_pageCount';
  String get zoomLabel => '${(_zoomLevel * 100).round()}%';

  bool get canGoPreviousPage => hasDocument && _pageNumber > 1;
  bool get canGoNextPage => hasDocument && _pageNumber < _pageCount;
  bool get canZoomIn => hasDocument && _zoomLevel < maxZoom;
  bool get canZoomOut => hasDocument && _zoomLevel > minZoom;

  /// Carrega um PDF já selecionado e validado (caminho local).
  ///
  /// A validação de extensão/conteúdo acontece antes, no seletor
  /// (`validatePdfPath`); aqui só conferimos se o arquivo ainda pode ser
  /// aberto antes de trocar o documento atual.
  Future<bool> loadSelection(
    PdfSelectionSuccess selection, {
    int initialPage = 1,
  }) async {
    _isLoading = true;
    _loadError = null;
    _notify();
    try {
      final path = selection.path;
      final file = File(path);
      if (!await file.exists()) {
        _loadError = 'Arquivo não encontrado: $path';
        return false;
      }
      _releaseDocument();
      _pdfFile = file;

      _archiveName = selection.name;
      _initialPage = initialPage < 1 ? 1 : initialPage;
      _documentRevision++;
      _resetViewState();
      return true;
    } catch (e) {
      debugPrint("Erro ao abrir o pdf: $e");
      _loadError = 'Não foi possível abrir o PDF.';
      return false;
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  /// Abre um PDF já conhecido pelo caminho (ex.: item do histórico).
  ///
  /// Retorna `false` quando o arquivo não existe ou não pôde ser aberto.
  Future<bool> loadFilePath(String path, {String? name, int initialPage = 1}) {
    final fileName = name ?? path.split(Platform.pathSeparator).last;
    return loadSelection(
      PdfSelectionSuccess(name: fileName, path: path),
      initialPage: initialPage,
    );
  }

  void setTool(PdfTool tool) {
    if (_tool == tool) return;
    _tool = tool;
    _notify();
  }

  /// Mantido para compatibilidade: alterna entre mover e selecionar texto.
  void textSelection() =>
      setTool(_tool == PdfTool.selection ? PdfTool.pan : PdfTool.selection);

  void zoomIn() => setZoom(_zoomLevel + zoomStep);

  void zoomOut() => setZoom(_zoomLevel - zoomStep);

  void setZoom(double value) {
    if (!hasDocument) return;
    final zoom = value.clamp(minZoom, maxZoom);
    if (zoom == _zoomLevel) return;
    _cancelZoomNotifyTimer();
    _zoomLevel = zoom;
    _applyZoom(zoom);
    _notify();
  }

  void resetZoom() => setZoom(minZoom);

  void previousPage() {
    if (!canGoPreviousPage) return;
    _goToPage(_pageNumber - 1);
  }

  void nextPage() {
    if (!canGoNextPage) return;
    _goToPage(_pageNumber + 1);
  }

  /// Navega para uma página específica, limitada ao total do documento.
  ///
  /// Usado pelos cards de anotação para voltar à página onde foram salvas.
  void goToPage(int page) {
    if (!hasDocument || _pageCount < 1) return;
    _goToPage(page.clamp(1, _pageCount));
  }

  /// Navega até o início de um trecho da página, mantendo o zoom atual.
  ///
  /// [area] é o primeiro retângulo do trecho, em coordenadas do PDF. Usado
  /// pelos cards de marcação.
  void goToArea(int page, PdfRect area) {
    if (!hasDocument || _pageCount < 1 || page < 1 || page > _pageCount) return;
    final controller = _pdfViewerController;
    if (!controller.isReady) {
      _goToPage(page);
      return;
    }
    final layouts = controller.layout.pageLayouts;
    if (page > layouts.length) return;
    final pageRect = layouts[page - 1];
    final rect = area
        .toRect(
          page: controller.document.pages[page - 1],
          scaledPageSize: pageRect.size,
        )
        .shift(pageRect.topLeft);
    final target = controller.calcMatrixFor(
      areaFocusPoint(rect, controller.visibleRect.width),
      zoom: _baseZoom * _zoomLevel,
    );
    if (_pageNumber != page) {
      _pageNumber = page;
      _notifyLater();
    }
    unawaited(
      controller.goTo(target, duration: const Duration(milliseconds: 150)),
    );
  }

  /// Ponto a centralizar para mostrar [area]. Com zoom alto, um trecho mais
  /// largo que a tela é alinhado pelo começo, para que o primeiro caractere
  /// continue visível.
  @visibleForTesting
  static Offset areaFocusPoint(Rect area, double visibleWidth) {
    return Offset(
      math.min(area.center.dx, area.left + visibleWidth * 0.4),
      area.center.dy,
    );
  }

  /// Navega mantendo o zoom atual: o `goToPage` do pdfrx reduz o zoom para
  /// caber a página inteira, o que desfaria o zoom escolhido pelo usuário.
  void _goToPage(int page) {
    final safePage = _pageCount > 0 ? page.clamp(1, _pageCount) : page;
    final controller = _pdfViewerController;
    if (!controller.isReady) {
      if (safePage >= 1 && _pageNumber != safePage) {
        _pageNumber = safePage;
        _notifyLater();
      }
      return;
    }
    final layouts = controller.layout.pageLayouts;
    if (safePage < 1 || safePage > layouts.length) return;
    final target = controller.calcMatrixFor(
      layouts[safePage - 1].center,
      zoom: _baseZoom * _zoomLevel,
    );
    // Atualiza a página na hora: cliques seguidos não devem mirar a mesma
    // página enquanto a animação anterior não termina.
    if (_pageNumber != safePage) {
      _pageNumber = safePage;
      _notifyLater();
    }
    unawaited(
      controller.goTo(target, duration: const Duration(milliseconds: 150)),
    );
  }

  void _applyZoom(double level) {
    final controller = _pdfViewerController;
    if (!controller.isReady) return;
    final target = _baseZoom * level;
    if (!(target > 0) || !target.isFinite) return;
    unawaited(
      controller.setZoom(
        controller.visibleRect.center,
        target,
        duration: Duration.zero,
      ),
    );
  }

  /// Callback do renderizador: o documento é a fonte de verdade.
  ///
  /// Pode ser chamado mais de uma vez para o mesmo documento (relayout); nesse
  /// caso só atualizamos a contagem de páginas para não zerar página/zoom.
  void onDocumentLoaded(int pageCount) {
    _cancelZoomNotifyTimer();
    _pageCount = pageCount;
    if (_loadedRevision == _documentRevision) {
      _notifyLater();
      return;
    }
    _loadedRevision = _documentRevision;
    _pageNumber = pageCount < 1 ? 1 : _initialPage.clamp(1, pageCount);
    _captureBaseZoom();
    _notifyLater();
  }

  /// O zoom "100%" é o enquadramento inicial calculado pelo renderizador,
  /// que depende do tamanho da página e do viewport.
  void _captureBaseZoom() {
    final zoom = _pdfViewerController.isReady
        ? _pdfViewerController.currentZoom
        : 1.0;

    _baseZoom = zoom.isFinite && zoom > 0 ? zoom : 1.0;
    _zoomLevel = minZoom;
  }

  void _handleControllerChanged() {
    final controller = _pdfViewerController;
    if (!controller.isReady) return;
    onZoomLevelChanged(controller.currentZoom);
  }

  void onPageChanged(int? pageNumber) {
    if (pageNumber == null || pageNumber == _pageNumber) return;
    _pageNumber = pageNumber;
    _notifyLater();
  }

  /// O zoom muda continuamente durante gestos; o estado muda na hora, mas a UI
  /// só é notificada no máximo a cada [zoomNotifyInterval].
  ///
  /// [zoom] é a escala absoluta do renderizador; convertemos para o nível
  /// relativo exibido na interface.
  void onZoomLevelChanged(double zoom) {
    if (!zoom.isFinite || zoom <= 0 || _baseZoom <= 0) return;
    final level = zoom / _baseZoom;
    if ((_zoomLevel - level).abs() < 0.005) return;
    _zoomLevel = level;
    _zoomNotifyTimer ??= Timer(zoomNotifyInterval, () {
      _zoomNotifyTimer = null;
      _notify();
    });
  }

  void clear() {
    _releaseDocument();
    _documentRevision++;
    _resetViewState();
    _notify();
  }

  void _releaseDocument() {
    _pdfFile = null;
    _archiveName = null;
    _initialPage = 1;
    _loadError = null;
  }

  void _resetViewState() {
    _cancelZoomNotifyTimer();
    _pageNumber = 1;
    _pageCount = 0;
    _zoomLevel = 1.0;
    _baseZoom = 1.0;
    _loadedRevision = -1;
  }

  void _cancelZoomNotifyTimer() {
    _zoomNotifyTimer?.cancel();
    _zoomNotifyTimer = null;
  }

  /// Evita notificar durante o build/layout do renderizador.
  void _notifyLater() => scheduleMicrotask(_notify);

  void _notify() {
    if (_isDisposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _cancelZoomNotifyTimer();
    _pdfViewerController.removeListener(_handleControllerChanged);
    _releaseDocument();
    super.dispose();
    // O filho PdfViewer já foi descartado antes daqui; devolve ao SO o que o
    // alocador nativo ainda mantinha reservado para imagens/páginas.
    NativeMemoryTrimmer.trim();
  }
}
