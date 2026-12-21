import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/widgets/floating_message.dart';
import '../features/annotations/data/annotations_repository_factory.dart';
import '../features/annotations/domain/annotation.dart';
import '../features/annotations/domain/annotations_controller.dart';
import '../features/annotations/presentation/widgets/annotation_name_dialog.dart';
import '../features/annotations/presentation/widgets/annotations_panel.dart';
import '../features/history/data/history_repository_factory.dart';
import '../features/history/domain/reading_history.dart';
import '../features/history/domain/reading_history_entry.dart';
import '../features/home/presentation/home_page.dart';
import '../features/markings/data/markings_repository_factory.dart';
import '../features/markings/domain/marking.dart';
import '../features/markings/domain/markings_controller.dart';
import '../features/settings/data/settings_repository_factory.dart';
import '../features/settings/domain/app_settings.dart';
import '../features/settings/domain/settings_controller.dart';
import '../features/settings/presentation/settings_page.dart';
import '../features/settings/presentation/viewer_settings_page.dart';
import '../features/viewer/data/pdf_file_picker.dart';
import '../features/viewer/domain/overlay_appearance.dart';
import '../features/viewer/domain/pdf_selection.dart';
import '../features/viewer/domain/performance/performance_metric.dart';
import '../features/viewer/domain/selection/selection_markup.dart';
import '../features/viewer/presentation/viewer_page.dart';
import '../features/markings/domain/marking_coordinator.dart';

class DetiumApp extends StatefulWidget {
  const DetiumApp({
    super.key,
    this.history,
    this.pickPdf,
    this.annotations,
    this.markings,
    this.settings,
  });

  /// Histórico injetável (testes). Em produção usa o repositório da plataforma.
  final ReadingHistory? history;

  /// Seletor injetável (testes). Em produção usa [pickValidatedPdf].
  final PdfPicker? pickPdf;

  /// Controlador de anotações injetável (testes). Em produção usa JSON no
  /// diretório de suporte do app (desktop/mobile).
  final AnnotationsController? annotations;

  /// Controlador de marcações injetável (testes). Em produção usa JSON no
  /// diretório de suporte do app (desktop/mobile).
  final MarkingsController? markings;

  /// Controlador de preferências injetável (testes). Em produção usa JSON no
  /// diretório de suporte do app (desktop/mobile).
  final SettingsController? settings;

  @override
  State<DetiumApp> createState() => _DetiumAppState();
}

class _DetiumAppState extends State<DetiumApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final ReadingHistory _history;
  late final bool _ownsHistory;
  late final AnnotationsController _annotations;
  late final bool _ownsAnnotations;
  late final MarkingsController _markings;
  late final MarkingCoordinator _markingCoordinator;
  late final bool _ownsMarkings;
  late final SettingsController _settingsController;
  late final bool _ownsSettings;
  late final ValueNotifier<PerformanceMetricsConfig> _performanceConfig;
  late final ValueNotifier<double> _mouseScrollAmount;
  late final ValueNotifier<bool> _contextMenuFollowsPdf;
  late final ValueNotifier<ViewerOverlayAppearance> _overlayAppearance;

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

    _ownsMarkings = widget.markings == null;

    _markings =
        widget.markings ??
        MarkingsController(repository: createMarkingsRepository());
    unawaited(_markings.load());

    _ownsSettings = widget.settings == null;
    _settingsController =
        widget.settings ??
        SettingsController(repository: createSettingsRepository());

    _markingCoordinator = MarkingCoordinator(
      controller: _markings,
      highlightColor: () => MarkingColor.values.firstWhere(
        (color) =>
            color.name ==
            _settingsController.settings.viewerHighlightColor.name,
      ),
    );

    _performanceConfig = ValueNotifier(_readPerformanceConfig());
    _mouseScrollAmount = ValueNotifier(_readMouseScrollAmount());
    _contextMenuFollowsPdf = ValueNotifier(_readContextMenuFollowsPdf());
    _overlayAppearance = ValueNotifier(_readOverlayAppearance());
    _settingsController.addListener(_syncPerformanceConfig);
    _settingsController.addListener(_syncMouseScrollAmount);
    _settingsController.addListener(_syncContextMenuFollowsPdf);
    _settingsController.addListener(_syncOverlayAppearance);
    unawaited(_settingsController.load());
  }

  PerformanceMetricsConfig _readPerformanceConfig() {
    final settings = _settingsController.settings;
    return PerformanceMetricsConfig(
      enabled: settings.debugEnabled,
      refreshInterval: Duration(milliseconds: settings.debugRefreshIntervalMs),
      showFps: settings.debugShowFps,
      showPageLoad: settings.debugShowPageLoad,
      showMemory: settings.debugShowMemory,
      showStorage: settings.debugShowStorage,
    );
  }

  void _syncPerformanceConfig() {
    final next = _readPerformanceConfig();
    if (next == _performanceConfig.value) return;
    _performanceConfig.value = next;
  }

  double _readMouseScrollAmount() {
    return _settingsController.settings.viewerMouseScrollAmount;
  }

  void _syncMouseScrollAmount() {
    final next = _readMouseScrollAmount();
    if (next == _mouseScrollAmount.value) return;
    _mouseScrollAmount.value = next;
  }

  bool _readContextMenuFollowsPdf() {
    return _settingsController.settings.viewerContextMenuPosition ==
        ViewerContextMenuPosition.followsPdf;
  }

  void _syncContextMenuFollowsPdf() {
    final next = _readContextMenuFollowsPdf();
    if (next == _contextMenuFollowsPdf.value) return;
    _contextMenuFollowsPdf.value = next;
  }

  ViewerOverlayAppearance _readOverlayAppearance() {
    final settings = _settingsController.settings;
    return ViewerOverlayAppearance(
      toolbarOpacity: settings.opacityOf(TransparentComponent.floatingToolbar),
      toolbarBlur: settings.blurOf(TransparentComponent.floatingToolbar),
      performancePanelOpacity: settings.opacityOf(
        TransparentComponent.performancePanel,
      ),
      performancePanelBlur: settings.blurOf(
        TransparentComponent.performancePanel,
      ),
      selectionMenuOpacity: settings.opacityOf(
        TransparentComponent.selectionMenu,
      ),
      selectionMenuBlur: settings.blurOf(TransparentComponent.selectionMenu),
    );
  }

  void _syncOverlayAppearance() {
    final next = _readOverlayAppearance();
    if (next == _overlayAppearance.value) return;
    _overlayAppearance.value = next;
  }

  @override
  void dispose() {
    if (_ownsHistory) _history.dispose();
    if (_ownsAnnotations) _annotations.dispose();
    if (_ownsMarkings) _markings.dispose();
    _settingsController.removeListener(_syncPerformanceConfig);
    _settingsController.removeListener(_syncMouseScrollAmount);
    _settingsController.removeListener(_syncContextMenuFollowsPdf);
    _settingsController.removeListener(_syncOverlayAppearance);
    _performanceConfig.dispose();
    _mouseScrollAmount.dispose();
    _contextMenuFollowsPdf.dispose();
    _overlayAppearance.dispose();
    if (_ownsSettings) _settingsController.dispose();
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
    return ListenableBuilder(
      listenable: _settingsController,
      builder: (context, _) => AnnotationsPanel(
        controller: _annotations,
        documentPath: documentPath,
        onOpenAnnotation: (annotation) => onGoToPage(annotation.page),
        onRemove: _removeAnnotation,
        opacity: _settingsController.settings.opacityOf(
          TransparentComponent.annotationsPanel,
        ),
        blur: _settingsController.settings.blurOf(
          TransparentComponent.annotationsPanel,
        ),
      ),
    );
  }

  Future<void> _annotateSelection(
    BuildContext context,
    String documentPath,
    String documentName,
    SelectionMarkup selection,
  ) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => AnnotationNameDialog(
        selectedText: selection.text,
        pageNumber: selection.page,
      ),
    );
    if (name == null || !mounted) return;
    final annotation = await _annotations.add(
      documentPath: documentPath,
      documentName: documentName,
      name: name,
      text: selection.text,
      page: selection.page,
    );
    // Toda anotação nasce com uma marcação vinculada, usando o mesmo trecho.
    // Quadrados já marcados são ignorados: só as áreas novas são salvas; se
    // nada sobrar, a marcação existente é mantida sem duplicar.
    final spans = _markingCoordinator.toMarkingSpans(selection);
    final unmarked = _markings.unmarkedSpans(
      documentPath: documentPath,
      spans: spans,
    );
    if (unmarked.isNotEmpty) {
      await _markings.add(
        documentPath: documentPath,
        documentName: documentName,
        mode: MarkingMode.annotation,
        annotationId: annotation.id,
        text: selection.text,
        page: selection.page,
        color: _markingCoordinator.highlightColor(),
        spans: unmarked,
      );
    }
    if (!context.mounted) return;
    showFloatingMessage(context, 'Anotação salva.');
  }

  Future<void> _freeMarking(
    BuildContext context,
    String documentPath,
    String documentName,
    SelectionMarkup selection,
  ) async {
    final spans = _markingCoordinator.toMarkingSpans(selection);
    if (!context.mounted) return;
    if (spans.isEmpty) {
      // Sem geometria a marcação não teria onde ser pintada nem removida.
      showFloatingMessage(context, 'Não foi possível marcar este trecho.');
      return;
    }
    // Clicar de novo no mesmo trecho de uma marcação livre remove o destaque.
    // Marcações vinculadas a anotações só saem quando a anotação é excluída
    // pelo botão do painel de anotações.
    if (await _markings.removeMatchingFreeMarking(
      documentPath: documentPath,
      text: selection.text,
      spans: spans,
    )) {
      return;
    }
    if (!context.mounted) return;
    if (_markings.isAlreadyMarked(
      documentPath: documentPath,
      text: selection.text,
      spans: spans,
    )) {
      showFloatingMessage(context, 'esta parte do texto já está marcada.');
      return;
    }
    // Se a seleção mistura trecho novo com trecho já marcado, salva apenas as
    // áreas ainda não cobertas; os quadrados já marcados são ignorados.
    final unmarked = _markings.unmarkedSpans(
      documentPath: documentPath,
      spans: spans,
    );
    if (unmarked.isEmpty) {
      showFloatingMessage(context, 'esta parte do texto já está marcada.');
      return;
    }
    await _markings.add(
      documentPath: documentPath,
      documentName: documentName,
      mode: MarkingMode.free,
      text: selection.text,
      page: selection.page,
      color: _markingCoordinator.highlightColor(),
      spans: unmarked,
    );
  }

  Future<void> _removeAnnotation(Annotation annotation) async {
    await _annotations.remove(annotation.id);
    await _markings.removeByAnnotationId(annotation.id);
  }

  void _openSettings() {
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return;
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => SettingsPage(controller: _settingsController),
        ),
      ),
    );
  }

  void _openViewerSettings() {
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return;
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => ViewerSettingsPage(controller: _settingsController),
        ),
      ),
    );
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
                markingsListenable: _markings,
                markingsOverlayBuilder: _markingCoordinator.buildOverlay,
                onFreeMarking: _freeMarking,
                startWithSelection:
                    _settingsController.settings.viewerStartWithSelection,
                openAnnotationsOnStart:
                    _settingsController.settings.viewerOpenAnnotationsOnStart,
                onOpenViewerSettings: _openViewerSettings,
                performanceConfig: _performanceConfig,
                mouseScrollAmount: _mouseScrollAmount,
                contextMenuFollowsPdf: _contextMenuFollowsPdf,
                overlayAppearance: _overlayAppearance,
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
            markingsListenable: _markings,
            markingsOverlayBuilder: _markingCoordinator.buildOverlay,
            onFreeMarking: _freeMarking,
            startWithSelection:
                _settingsController.settings.viewerStartWithSelection,
            openAnnotationsOnStart:
                _settingsController.settings.viewerOpenAnnotationsOnStart,
            onOpenViewerSettings: _openViewerSettings,
            performanceConfig: _performanceConfig,
            mouseScrollAmount: _mouseScrollAmount,
            contextMenuFollowsPdf: _contextMenuFollowsPdf,
            overlayAppearance: _overlayAppearance,
          ),
        ),
      ),
    );
    return null;
  }

  ThemeData _buildTheme(Brightness brightness) {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: Color(_settingsController.settings.accentColor.argb),
        brightness: brightness,
      ),
    );
  }

  ThemeMode get _themeMode => switch (_settingsController.settings.themeMode) {
    AppThemeMode.system => ThemeMode.system,
    AppThemeMode.light => ThemeMode.light,
    AppThemeMode.dark => ThemeMode.dark,
  };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _settingsController,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Detium',
          navigatorKey: _navigatorKey,
          theme: _buildTheme(Brightness.light),
          darkTheme: _buildTheme(Brightness.dark),
          themeMode: _themeMode,
          home: HomePage(
            history: _history,
            onOpenPdf: _openPdf,
            onOpenRecent: _openRecent,
            onOpenSettings: _openSettings,
          ),
        );
      },
    );
  }
}
