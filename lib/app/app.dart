import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../features/annotations/data/annotations_repository_factory.dart';
import '../features/annotations/domain/annotations_controller.dart';
import '../features/annotations/presentation/widgets/annotation_name_dialog.dart';
import '../features/annotations/presentation/widgets/annotations_panel.dart';
import '../features/history/data/history_repository_factory.dart';
import '../features/history/domain/reading_history.dart';
import '../features/history/domain/reading_history_entry.dart';
import '../features/home/presentation/home_page.dart';
import '../features/viewer/data/pdf_file_picker.dart';
import '../features/viewer/domain/pdf_selection.dart';
import '../features/viewer/presentation/viewer_page.dart';

class DetiumApp extends StatefulWidget {
  const DetiumApp({
    super.key,
    this.history,
    this.pickPdf,
    this.annotations,
  });

  /// Histórico injetável (testes). Em produção usa o repositório da plataforma.
  final ReadingHistory? history;

  /// Seletor injetável (testes). Em produção usa [pickValidatedPdf].
  final PdfPicker? pickPdf;

  /// Controlador de anotações injetável (testes). Em produção usa JSON no
  /// diretório de suporte do app (desktop) ou memória (web).
  final AnnotationsController? annotations;

  @override
  State<DetiumApp> createState() => _DetiumAppState();
}

class _DetiumAppState extends State<DetiumApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final ReadingHistory _history;
  late final bool _ownsHistory;
  late final AnnotationsController _annotations;
  late final bool _ownsAnnotations;

  PdfPicker get _pickPdf => widget.pickPdf ?? pickValidatedPdf;

  @override
  void initState() {
    super.initState();
    _ownsHistory = widget.history == null;
    _history =
        widget.history ??
        ReadingHistory(repository: createReadingHistoryRepository());
    unawaited(_history.load());

    _ownsAnnotations = widget.annotations == null;
    _annotations =
        widget.annotations ??
        AnnotationsController(repository: createAnnotationsRepository());
    unawaited(_annotations.load());
  }

  @override
  void dispose() {
    if (_ownsHistory) _history.dispose();
    if (_ownsAnnotations) _annotations.dispose();
    super.dispose();
  }

  void _handleDocumentOpened(
    String path,
    String name,
    int pageCount,
    int pageNumber,
  ) {
    unawaited(
      _history.recordOpened(
        path: path,
        name: name,
        pageCount: pageCount,
        pageNumber: pageNumber,
      ),
    );
  }

  void _handleProgressChanged(String path, int pageNumber, int pageCount) {
    unawaited(
      _history.updateProgress(
        path: path,
        pageNumber: pageNumber,
        pageCount: pageCount,
      ),
    );
  }

  Widget _buildAnnotationsPanel(
    BuildContext context,
    String? documentPath,
    ValueChanged<int> onGoToPage,
  ) {
    return AnnotationsPanel(
      controller: _annotations,
      documentPath: documentPath,
      onOpenAnnotation: (annotation) => onGoToPage(annotation.page),
    );
  }

  Future<void> _annotateSelection(
    BuildContext context,
    String documentPath,
    String documentName,
    int page,
    String text,
  ) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => AnnotationNameDialog(
        selectedText: text,
        pageNumber: page,
      ),
    );
    if (name == null || !mounted) return;
    await _annotations.add(
      documentPath: documentPath,
      documentName: documentName,
      name: name,
      text: text,
      page: page,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Anotação salva.')));
  }

  /// Só empurra o leitor depois que o seletor devolve um PDF validado.
  Future<String?> _openPdf() async {
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return 'Não foi possível abrir o PDF.';

    final picker = _pickPdf;
    final result = await picker();
    if (!mounted) return null;

    switch (result) {
      case PdfSelectionCancelled():
        return null;
      case PdfSelectionFailure(:final message):
        return message;
      case final PdfSelectionSuccess selection:
        unawaited(
          navigator.push(
            MaterialPageRoute<void>(
              builder: (_) => PdfViewerPage(
                initialSelection: selection,
                pickPdf: picker,
                onDocumentOpened: _handleDocumentOpened,
                onProgressChanged: _handleProgressChanged,
                annotationsPanelBuilder: _buildAnnotationsPanel,
                onAnnotateSelection: _annotateSelection,
              ),
            ),
          ),
        );
        return null;
    }
  }

  /// Valida o arquivo do histórico antes de entrar no leitor.
  Future<String?> _openRecent(ReadingHistoryEntry entry) async {
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return 'Não foi possível abrir o PDF.';

    final result = await validatePdfPath(entry.path, name: entry.name);
    if (!mounted) return null;
    if (result is PdfSelectionFailure) return result.message;
    if (result is! PdfSelectionSuccess) return null;

    unawaited(
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => PdfViewerPage(
            initialSelection: result,
            initialPage: entry.resumePage,
            pickPdf: _pickPdf,
            onDocumentOpened: _handleDocumentOpened,
            onProgressChanged: _handleProgressChanged,
            annotationsPanelBuilder: _buildAnnotationsPanel,
            onAnnotateSelection: _annotateSelection,
          ),
        ),
      ),
    );
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Detium',
      navigatorKey: _navigatorKey,
      home: HomePage(
        history: _history,
        onOpenPdf: _openPdf,
        onOpenRecent: _openRecent,
      ),
    );
  }
}
