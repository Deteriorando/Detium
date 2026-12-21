import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../features/history/domain/reading_history_entry.dart';
import '../../features/settings/domain/settings_controller.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/settings/presentation/viewer_settings_page.dart';
import '../../features/viewer/data/pdf_file_picker.dart';
import '../../features/viewer/domain/overlay_appearance.dart';
import '../../features/viewer/domain/pdf_selection.dart';
import '../../features/viewer/domain/performance/performance_metric.dart';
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
    required this.overlayAppearance,
  });

  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  final SettingsController settingsController;
  final PdfPicker pickPdf;
  final ReadingHistoryRecorder historyRecorder;
  final AnnotationsMarkingsOrchestrator annotationsOrchestrator;
  final ValueListenable<PerformanceMetricsConfig> performanceConfig;
  final ValueListenable<double> mouseScrollAmount;
  final ValueListenable<bool> contextMenuFollowsPdf;
  final ValueListenable<ViewerOverlayAppearance> overlayAppearance;

  /// Abre a tela geral de configurações.
  void openSettings() {
    _push((_) => SettingsPage(controller: settingsController));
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
              builder: (_) => _buildViewerPage(selection: selection),
            ),
          ),
        );
        return null;
    }
  }

  /// Valida o arquivo do histórico antes de entrar no leitor.
  Future<String?> openRecent(ReadingHistoryEntry entry) async {
    final navigator = navigatorKey.currentState;
    if (navigator == null) return 'Não foi possível abrir o PDF.';

    final result = await validatePdfPath(entry.path, name: entry.name);
    if (!navigator.mounted) return null;
    if (result is PdfSelectionFailure) return result.message;
    if (result is! PdfSelectionSuccess) return null;

    unawaited(
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => _buildViewerPage(
            selection: result,
            initialPage: entry.resumePage,
          ),
        ),
      ),
    );
    return null;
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
      onAnnotateSelection: annotationsOrchestrator.annotateSelection,
      markingsListenable: annotationsOrchestrator.markings,
      markingsOverlayBuilder: annotationsOrchestrator.buildMarkingOverlay,
      onFreeMarking: annotationsOrchestrator.freeMarking,
      startWithSelection: settings.viewerStartWithSelection,
      openAnnotationsOnStart: settings.viewerOpenAnnotationsOnStart,
      onOpenViewerSettings: openViewerSettings,
      performanceConfig: performanceConfig,
      mouseScrollAmount: mouseScrollAmount,
      contextMenuFollowsPdf: contextMenuFollowsPdf,
      overlayAppearance: overlayAppearance,
    );
  }
}
