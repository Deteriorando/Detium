import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

/// Ferramentas de interação do visualizador disponíveis na barra flutuante.
enum PdfTool { pan, selection }

class PdfEngine with ChangeNotifier {
  Uint8List? _pdfBytes;
  File? _pdfFile;
  String? _archiveName;
  bool _isLoading = false;
  final PdfViewerController _pdfViewerController = PdfViewerController();

  PdfTool _tool = PdfTool.pan;
  int _pageNumber = 1;
  int _pageCount = 0;
  double _zoomLevel = 1.0;
  bool _isDisposed = false;

  static const double minZoom = 1.0;
  static const double maxZoom = 3.0;
  static const double zoomStep = 0.25;

  Uint8List? get pdfBytes => _pdfBytes;
  File? get pdfFile => _pdfFile;
  String? get archiveName => _archiveName;
  bool get isLoading => _isLoading;
  bool get hasDocument => _pdfBytes != null || _pdfFile != null;
  PdfViewerController get pdfViewerController => _pdfViewerController;

  PdfTool get tool => _tool;
  bool get isSelection => _tool == PdfTool.selection;

  int get pageNumber => _pageNumber;
  int get pageCount => _pageCount;
  double get zoomLevel => _zoomLevel;

  String get pageLabel => _pageCount == 0 ? '– / –' : '$_pageNumber / $_pageCount';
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
      notifyListeners();
      final pickedFile = result.files.single;

      _pdfBytes = null;
      _pdfFile = null;

      // Plataform Verification for web
      if (kIsWeb) {
        final bytes = pickedFile.bytes;
        if (bytes == null) return;
        _pdfBytes = bytes;
      } else {
        final path = pickedFile.path;
        if (path == null) return;
        _pdfFile = File(path);
      }

      _archiveName = pickedFile.name;
      _resetDocumentState();
    } catch (e) {
      debugPrint("Erro ao abrir o pdf: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setTool(PdfTool tool) {
    if (_tool == tool) return;
    _tool = tool;
    notifyListeners();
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
    pdfViewerController.zoomLevel = zoom;
    _zoomLevel = zoom;
    notifyListeners();
  }

  void resetZoom() => setZoom(minZoom);

  void previousPage() {
    if (!canGoPreviousPage) return;
    pdfViewerController.previousPage();
  }

  void nextPage() {
    if (!canGoNextPage) return;
    pdfViewerController.nextPage();
  }

  // Callbacks do SfPdfViewer: o documento é a fonte de verdade.
  void onDocumentLoaded(int pageCount) {
    _pageCount = pageCount;
    _pageNumber = 1;
    _zoomLevel = pdfViewerController.zoomLevel;
    _notifyLater();
  }

  void onPageChanged(int pageNumber) {
    if (_pageNumber == pageNumber) return;
    _pageNumber = pageNumber;
    _notifyLater();
  }

  void onZoomLevelChanged(double zoomLevel) {
    if (_zoomLevel == zoomLevel) return;
    _zoomLevel = zoomLevel;
    _notifyLater();
  }

  void clear() {
    //Clear all variables of memory.
    _pdfBytes = null;
    _pdfFile = null;
    _archiveName = null;
    _resetDocumentState();
    notifyListeners();
  }

  void _resetDocumentState() {
    _pageNumber = 1;
    _pageCount = 0;
    _zoomLevel = 1.0;
  }

  /// Evita notificar durante o build/layout do SfPdfViewer.
  void _notifyLater() => scheduleMicrotask(() {
        if (_isDisposed) return;
        notifyListeners();
      });

  @override
  void dispose() {
    _isDisposed = true;
    _pdfViewerController.dispose();
    super.dispose();
  }
}
