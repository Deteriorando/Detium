import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:pdfrx/pdfrx.dart';

import '../data/pdf_blob.dart';
import 'pdf_tool.dart';

/// Estado do leitor e ponte com o renderizador (pdfrx/PDFium).
///
/// O nível de zoom exposto aqui é *relativo* ao enquadramento inicial da página:
/// 1.0 = página ajustada à janela. O renderizador trabalha com escala absoluta,
/// então convertemos entre as duas nos dois sentidos.
class PdfEngine with ChangeNotifier {
  Uint8List? _pdfBytes;
  String? _pdfUrl;
  File? _pdfFile;
  String? _archiveName;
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

  Uint8List? get pdfBytes => _pdfBytes;
  String? get pdfUrl => _pdfUrl;
  File? get pdfFile => _pdfFile;
  String? get archiveName => _archiveName;
  bool get isLoading => _isLoading;
  bool get hasDocument =>
      _pdfBytes != null || _pdfUrl != null || _pdfFile != null;
  PdfViewerController get pdfViewerController => _pdfViewerController;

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

  Future<void> selectAndLoad() async {
    try {
      //Get file PDF with FilePicker
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: kIsWeb,
      );

      if (result == null) return;

      _isLoading = true;
      _notify();
      final pickedFile = result.files.single;

      _releaseDocument();

      // Plataform Verification for web
      if (kIsWeb) {
        final bytes = pickedFile.bytes;
        if (bytes == null) return;
        final url = createPdfBlobUrl(bytes);
        if (url != null) {
          // O navegador fica com o arquivo; não guardamos outra cópia em Dart.
          _pdfUrl = url;
        } else {
          _pdfBytes = bytes;
        }
      } else {
        final path = pickedFile.path;
        if (path == null) return;
        _pdfFile = File(path);
      }

      _archiveName = pickedFile.name;
      _documentRevision++;
      _resetViewState();
    } catch (e) {
      debugPrint("Erro ao abrir o pdf: $e");
    } finally {
      _isLoading = false;
      _notify();
    }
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

  /// Navega mantendo o zoom atual: o `goToPage` do pdfrx reduz o zoom para
  /// caber a página inteira, o que desfaria o zoom escolhido pelo usuário.
  void _goToPage(int page) {
    final controller = _pdfViewerController;
    if (!controller.isReady) return;
    final layouts = controller.layout.pageLayouts;
    if (page < 1 || page > layouts.length) return;
    final target = controller.calcMatrixFor(
      layouts[page - 1].center,
      zoom: _baseZoom * _zoomLevel,
    );
    // Atualiza a página na hora: cliques seguidos não devem mirar a mesma
    // página enquanto a animação anterior não termina.
    if (_pageNumber != page) {
      _pageNumber = page;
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
    _pageNumber = 1;
    _captureBaseZoom();
    _notifyLater();
  }

  /// O zoom "100%" é o enquadramento inicial calculado pelo renderizador,
  /// que depende do tamanho da página e do viewport.
  void _captureBaseZoom() {
    final zoom = _pdfViewerController.isReady
        ? _pdfViewerController.currentZoom : 1.0;
        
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
    final url = _pdfUrl;
    if (url != null) revokePdfBlobUrl(url);
    _pdfBytes = null;
    _pdfUrl = null;
    _pdfFile = null;
    _archiveName = null;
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
  }
}
