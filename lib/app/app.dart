import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../features/annotations/data/annotations_repository_factory.dart';
import '../features/annotations/domain/annotations_controller.dart';
import '../features/history/data/history_repository_factory.dart';
import '../features/history/domain/reading_history.dart';
import '../features/home/presentation/home_page.dart';
import '../features/markings/data/markings_repository_factory.dart';
import '../features/markings/domain/marking.dart';
import '../features/markings/domain/markings_controller.dart';
import '../features/settings/data/settings_repository_factory.dart';
import '../features/settings/domain/app_settings.dart';
import '../features/settings/domain/settings_controller.dart';
import '../features/viewer/data/pdf_file_picker.dart';
import '../features/viewer/domain/overlay_appearance.dart';
import '../features/viewer/domain/pdf_selection.dart';
import '../features/viewer/domain/performance/performance_metric.dart';
import 'controllers/annotations_markings_orchestrator.dart';
import 'controllers/app_pages_controller.dart';
import 'controllers/reading_history_recorder.dart';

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
  late final ReadingHistory _history;
  late final bool _ownsHistory;
  late final AnnotationsController _annotations;
  late final bool _ownsAnnotations;
  late final MarkingsController _markings;
  late final bool _ownsMarkings;
  late final SettingsController _settingsController;
  late final bool _ownsSettings;
  late final ValueNotifier<PerformanceMetricsConfig> _performanceConfig;
  late final ValueNotifier<double> _mouseScrollAmount;
  late final ValueNotifier<bool> _contextMenuFollowsPdf;
  late final ValueNotifier<ViewerOverlayAppearance> _overlayAppearance;
  late final ReadingHistoryRecorder _historyRecorder;
  late final AnnotationsMarkingsOrchestrator _annotationsOrchestrator;
  late final AppPagesController _pagesController;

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

    _performanceConfig = ValueNotifier(_readPerformanceConfig());
    _mouseScrollAmount = ValueNotifier(_readMouseScrollAmount());
    _contextMenuFollowsPdf = ValueNotifier(_readContextMenuFollowsPdf());
    _overlayAppearance = ValueNotifier(_readOverlayAppearance());
    _settingsController.addListener(_syncPerformanceConfig);
    _settingsController.addListener(_syncMouseScrollAmount);
    _settingsController.addListener(_syncContextMenuFollowsPdf);
    _settingsController.addListener(_syncOverlayAppearance);
    unawaited(_settingsController.load());

    _historyRecorder = ReadingHistoryRecorder(history: _history);
    _annotationsOrchestrator = AnnotationsMarkingsOrchestrator(
      annotations: _annotations,
      markings: _markings,
      settingsController: _settingsController,
      highlightColor: () => MarkingColor.values.firstWhere(
        (color) =>
            color.name ==
            _settingsController.settings.viewerHighlightColor.name,
      ),
    );
    _pagesController = AppPagesController(
      settingsController: _settingsController,
      pickPdf: _pickPdf,
      historyRecorder: _historyRecorder,
      annotationsOrchestrator: _annotationsOrchestrator,
      performanceConfig: _performanceConfig,
      mouseScrollAmount: _mouseScrollAmount,
      contextMenuFollowsPdf: _contextMenuFollowsPdf,
      overlayAppearance: _overlayAppearance,
    );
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
          navigatorKey: _pagesController.navigatorKey,
          theme: _buildTheme(Brightness.light),
          darkTheme: _buildTheme(Brightness.dark),
          themeMode: _themeMode,
          home: HomePage(
            history: _history,
            onOpenPdf: _pagesController.openPdf,
            onOpenRecent: _pagesController.openRecent,
            onOpenSettings: _pagesController.openSettings,
          ),
        );
      },
    );
  }
}
