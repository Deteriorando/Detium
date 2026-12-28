import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../features/drawing/domain/drawing_bar_side.dart';
import '../../features/drawing/domain/drawing_controller.dart';
import '../../features/discovery/data/directory_picker.dart';
import '../../features/discovery/domain/pdf_discovery.dart';
import '../../features/history/domain/reading_history_entry.dart';
import '../../features/library/domain/library_document.dart';
import '../../features/settings/domain/settings_controller.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/settings/presentation/viewer_settings_page.dart';
import '../../features/viewer/data/pdf_file_picker.dart';
import '../../features/viewer/domain/overlay_appearance.dart';
import '../../features/viewer/domain/pdf_selection.dart';
import '../../features/viewer/domain/performance/performance_metric.dart';
import '../../features/viewer/domain/selection_handle_shape.dart';
import '../../features/viewer/presentation/viewer_page.dart';
import 'annotations_markings_orchestrator.dart';
import 'reading_history_recorder.dart';

/// Controla o fluxo de navegação entre as páginas do app.
///
/// Mantém a chave do `Navigator`, abre as telas de configurações e só empurra
/// o leitor depois que o seletor ou o histórico devolvem um PDF validado.
class AppPagesController {
  AppPagesController({
    required this.settingsController,
    required this.pickPdf,
    required this.historyRecorder,
    required this.annotationsOrchestrator,
    required this.performanceConfig,
    required this.mouseScrollAmount,
    required this.contextMenuFollowsPdf,
    this.chooseColorBeforeMarking,
    required this.overlayAppearance,
    this.selectionHandleShape,
    this.drawingBarSide,
    this.pickDirectory,
    this.drawings,
  });

  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  final SettingsController settingsController;
  final PdfPicker pickPdf;
  final ReadingHistoryRecorder historyRecorder;
  final AnnotationsMarkingsOrchestrator annotationsOrchestrator;
  final ValueListenable<PerformanceMetricsConfig> performanceConfig;
  final ValueListenable<double> mouseScrollAmount;
  final ValueListenable<bool> contextMenuFollowsPdf;
  final ValueListenable<bool>? chooseColorBeforeMarking;
  final ValueListenable<ViewerOverlayAppearance> overlayAppearance;
  final ValueListenable<PdfSelectionHandleShape>? selectionHandleShape;
  final ValueListenable<DrawingBarSide>? drawingBarSide;
  final PickDirectoryCallback? pickDirectory;
  final DrawingController? drawings;

  /// Abre a tela geral de configurações.
  void openSettings() {
    _push(
      (_) => SettingsPage(
        controller: settingsController,
        pickDirectory: pickDirectory,
      ),
    );
  }

  /// Abre a tela de configurações do visualizador.
  void openViewerSettings() {
    _push((_) => ViewerSettingsPage(controller: settingsController));
  }

  /// Só empurra o leitor depois que o seletor devolve um PDF validado.
  Future<String?> openPdf() async {
    final navigator = navigatorKey.currentState;
    if (navigator == null) return 'Não foi possível abrir o PDF.';

    final result = await pickPdf();
    if (!navigator.mounted) return null;

    switch (result) {
      case PdfSelectionCancelled():
        return null;
      case PdfSelectionFailure(:final message):
        return message;
      case final PdfSelectionSuccess selection:
        unawaited(
          navigator.push(
            MaterialPageRoute<void>(
              builder: (_) => _buildViewerPage(
                selection: selection,
                initialPage: _resumePageFor(selection.path),
              ),
            ),
          ),
        );
        return null;
    }
  }

  /// Valida o arquivo e abre o documento da biblioteca no leitor.
  Future<String?> openLibraryDocument(LibraryDocument document) {
    return openPath(document.path, name: document.name);
  }

  /// Valida e abre um PDF escolhido nos resultados de descoberta.
  Future<String?> openDiscoveredPdf(DiscoveredPdf pdf) {
    return openPath(pdf.path, name: pdf.name);
  }

  /// Valida um caminho local e só entra no leitor se for um PDF acessível.
  ///
  /// Abre pelo caminho salvo e retoma a última página do documento no
  /// histórico, mesmo que o registro tenha sido criado por outra seção da Home.
  Future<String?> openPath(
    String path, {
    String? name,
    int? initialPage,
  }) async {
    final navigator = navigatorKey.currentState;
    if (navigator == null) return 'Não foi possível abrir o PDF.';

    final result = await validatePdfPath(path, name: name);
    if (!navigator.mounted) return null;
    if (result is PdfSelectionFailure) return result.message;
    if (result is! PdfSelectionSuccess) return null;

    unawaited(
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => _buildViewerPage(
            selection: result,
            initialPage: initialPage ?? _resumePageFor(result.path),
          ),
        ),
      ),
    );
    return null;
  }

  /// Valida o arquivo do histórico antes de entrar no leitor.
  Future<String?> openRecent(ReadingHistoryEntry entry) {
    return openPath(
      entry.path,
      name: entry.name,
      initialPage: entry.resumePage,
    );
  }

  int _resumePageFor(String path) {
    final entry = historyRecorder.history.findByPath(path);
    return entry?.resumePage ?? 1;
  }

  void _push(WidgetBuilder builder) {
    final navigator = navigatorKey.currentState;
    if (navigator == null) return;
    unawaited(navigator.push(MaterialPageRoute<void>(builder: builder)));
  }

  PdfViewerPage _buildViewerPage({
    required PdfSelectionSuccess selection,
    int initialPage = 1,
  }) {
    final settings = settingsController.settings;
    return PdfViewerPage(
      initialSelection: selection,
      initialPage: initialPage,
      pickPdf: pickPdf,
      onDocumentOpened: historyRecorder.recordOpened,
      onProgressChanged: historyRecorder.updateProgress,
      annotationsPanelBuilder: annotationsOrchestrator.buildAnnotationsPanel,
      drawingController: drawings,
      markingsManagementPanelBuilder:
          annotationsOrchestrator.buildMarkingsManagementPanel,
      onAnnotateSelection: annotationsOrchestrator.annotateSelection,
      markingsListenable: annotationsOrchestrator.markingsAppearance,
      markingsOverlayBuilder: annotationsOrchestrator.buildMarkingOverlay,
      onFreeMarking: annotationsOrchestrator.freeMarking,
      onConventionalMarking: annotationsOrchestrator.conventionalMarking,
      chooseColorBeforeMarking: chooseColorBeforeMarking,
      startWithSelection: settings.viewerStartWithSelection,
      openAnnotationsOnStart: settings.viewerOpenAnnotationsOnStart,
      onOpenViewerSettings: openViewerSettings,
      performanceConfig: performanceConfig,
      mouseScrollAmount: mouseScrollAmount,
      contextMenuFollowsPdf: contextMenuFollowsPdf,
      overlayAppearance: overlayAppearance,
      selectionHandleShape: selectionHandleShape,
      drawingBarSide: drawingBarSide,
    );
  }
}
