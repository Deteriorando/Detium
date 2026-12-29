import 'dart:async';
import 'dart:io' show Platform;

import 'package:material_ui/material_ui.dart';

import '../core/platform/app_capabilities.dart';
import '../core/platform/app_platform.dart';
import '../features/annotations/data/annotations_repository_factory.dart';
import '../features/annotations/domain/annotations_controller.dart';
import '../features/discovery/data/directory_picker.dart';
import '../features/discovery/data/pdf_access.dart';
import '../features/discovery/data/pdf_discovery_factory.dart';
import '../features/discovery/domain/pdf_discovery_controller.dart';
import '../features/discovery/domain/pdf_search_coordinator.dart';
import '../features/discovery/presentation/pdf_search_settings.dart';
import '../features/history/data/history_repository_factory.dart';
import '../features/history/domain/reading_history.dart';
import '../features/home/presentation/home_page.dart';
import '../features/library/data/library_repository_factory.dart';
import '../features/library/domain/library_controller.dart';
import '../features/drawing/data/json_drawings_repository.dart';
import '../features/drawing/domain/drawing_bar_side.dart';
import '../features/drawing/domain/drawing_controller.dart';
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
import '../features/viewer/domain/selection_behavior.dart';
import '../features/viewer/domain/selection_handle_shape.dart';
import '../features/update/data/github_release_client.dart';
import '../features/update/data/update_downloader.dart';
import '../features/update/data/update_platform_factory.dart';
import '../features/update/domain/update_controller.dart';
import '../features/update/presentation/update_dialog.dart';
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
    this.drawings,
    this.settings,
    this.library,
    this.discoveryController,
    this.pickDirectory,
    this.pdfAccess = const PdfAccess(),
    this.updateController,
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
  final DrawingController? drawings;

  /// Controlador de preferências injetável (testes). Em produção usa JSON no
  /// diretório de suporte do app (desktop/mobile).
  final SettingsController? settings;

  /// Biblioteca injetável (testes). Em produção usa SQLite.
  final LibraryController? library;

  /// Controlador de descoberta injetável (testes).
  final PdfDiscoveryController? discoveryController;

  /// Seletor de diretórios injetável (testes).
  final PickDirectoryCallback? pickDirectory;

  /// Permissão de leitura de PDFs injetável (testes).
  final PdfAccess pdfAccess;

  /// Controlador de atualizações injetável (testes). Em produção é criado
  /// apenas nas plataformas com atualização automática suportada.
  final UpdateController? updateController;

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
  late final DrawingController _drawings;
  late final SettingsController _settingsController;
  late final bool _ownsSettings;
  late final LibraryController _library;
  late final bool _ownsLibrary;
  PdfDiscoveryController? _discoveryController;
  bool _ownsDiscovery = false;
  PdfSearchCoordinator? _pdfSearch;
  late final ValueNotifier<PerformanceMetricsConfig> _performanceConfig;
  late final ValueNotifier<double> _mouseScrollAmount;
  late final ValueNotifier<bool> _contextMenuFollowsPdf;
  late final ValueNotifier<bool> _chooseColorBeforeMarking;
  late final ValueNotifier<ViewerOverlayAppearance> _overlayAppearance;
  late final ValueNotifier<PdfSelectionBehavior> _selectionBehavior;
  late final ValueNotifier<DrawingBarSide> _drawingBarSide;
  late final ReadingHistoryRecorder _historyRecorder;
  late final AnnotationsMarkingsOrchestrator _annotationsOrchestrator;
  late final AppPagesController _pagesController;
  UpdateController? _updateController;
  bool _ownsUpdateController = false;
  bool _updateDialogVisible = false;
  int _handledUpdateDialogRevision = 0;

  PdfPicker get _pickPdf => widget.pickPdf ?? pickValidatedPdf;

  PickDirectoryCallback get _pickDirectory =>
      widget.pickDirectory ?? pickDiscoveryDirectory;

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

    _drawings =
        widget.drawings ??
        DrawingController(repository: JsonDrawingsRepository());
    unawaited(_drawings.load());

    _ownsSettings = widget.settings == null;
    _settingsController =
        widget.settings ??
        SettingsController(repository: createSettingsRepository());

    _ownsLibrary = widget.library == null;
    _library =
        widget.library ??
        LibraryController(
          repository: createLibraryRepository(),
          inspector: createLibraryFileInspector(),
        );
    unawaited(_library.load());

    if (widget.discoveryController != null) {
      _discoveryController = widget.discoveryController;
    } else {
      final discovery = createPdfDiscovery();
      if (discovery != null) {
        _discoveryController = PdfDiscoveryController(
          discovery: discovery,
          library: _library,
        );
        _ownsDiscovery = true;
      }
    }
    final discoveryController = _discoveryController;
    if (discoveryController != null && supportsPdfDiscovery) {
      _pdfSearch = PdfSearchCoordinator(
        settings: _settingsController,
        discovery: discoveryController,
        access: widget.pdfAccess,
        isAndroid: Platform.isAndroid,
      );
    }

    _performanceConfig = ValueNotifier(_readPerformanceConfig());
    _mouseScrollAmount = ValueNotifier(_readMouseScrollAmount());
    _contextMenuFollowsPdf = ValueNotifier(_readContextMenuFollowsPdf());
    _chooseColorBeforeMarking = ValueNotifier(_readChooseColorBeforeMarking());
    _overlayAppearance = ValueNotifier(_readOverlayAppearance());
    _selectionBehavior = ValueNotifier(_readSelectionBehavior());
    _drawingBarSide = ValueNotifier(_readDrawingBarSide());
    _settingsController.addListener(_syncPerformanceConfig);
    _settingsController.addListener(_syncMouseScrollAmount);
    _settingsController.addListener(_syncContextMenuFollowsPdf);
    _settingsController.addListener(_syncChooseColorBeforeMarking);
    _settingsController.addListener(_syncOverlayAppearance);
    _settingsController.addListener(_syncSelectionBehavior);
    _settingsController.addListener(_syncDrawingBarSide);
    unawaited(_settingsController.load());

    _historyRecorder = ReadingHistoryRecorder(
      history: _history,
      library: _library,
    );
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
      chooseColorBeforeMarking: _chooseColorBeforeMarking,
      overlayAppearance: _overlayAppearance,
      selectionBehavior: _selectionBehavior,
      drawingBarSide: _drawingBarSide,
      pickDirectory: _pickDirectory,
      drawings: _drawings,
    );
    _initializeUpdates();
  }

  void _initializeUpdates() {
    _ownsUpdateController = widget.updateController == null;
    if (widget.updateController != null) {
      _updateController = widget.updateController;
    } else {
      final platform = createUpdatePlatform();
      if (platform != null) {
        final client = GithubReleaseClient();
        final downloader = UpdateDownloader();
        _updateController = UpdateController(
          platform: platform,
          fetchLatest: client.fetchLatest,
          download: downloader.download,
          savePendingData: _flushPendingData,
          onDispose: () {
            client.close();
            downloader.close();
          },
        );
      }
    }
    final updateController = _updateController;
    if (updateController == null) return;
    updateController.addListener(_onUpdateChanged);
    unawaited(updateController.initialize());
  }

  Future<void> _flushPendingData() async {
    await Future.wait<void>([
      _settingsController.flush(),
      _annotations.flush(),
      _markings.flush(),
      _history.close(),
      _library.close(),
    ]);
  }

  void _onUpdateChanged() {
    final controller = _updateController;
    if (controller == null || !mounted) return;
    final revision = controller.dialogRevision;
    if (revision <= _handledUpdateDialogRevision) return;
    _handledUpdateDialogRevision = revision;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _presentUpdateDialog(controller);
    });
  }

  void _presentUpdateDialog(UpdateController controller) {
    if (_updateDialogVisible || controller.phase != UpdatePhase.available) {
      return;
    }
    final navigator = _pagesController.navigatorKey.currentState;
    final context = _pagesController.navigatorKey.currentContext;
    if (navigator == null || context == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _presentUpdateDialog(controller);
      });
      return;
    }
    _updateDialogVisible = true;
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => UpdateDialog(controller: controller),
      ).whenComplete(() {
        _updateDialogVisible = false;
      }),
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

  bool _readChooseColorBeforeMarking() {
    return _settingsController.settings.viewerChooseColorBeforeMarking;
  }

  void _syncChooseColorBeforeMarking() {
    final next = _readChooseColorBeforeMarking();
    if (next == _chooseColorBeforeMarking.value) return;
    _chooseColorBeforeMarking.value = next;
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

  PdfSelectionBehavior _readSelectionBehavior() {
    final settings = _settingsController.settings;
    final handleShape = switch (settings.selectionHandleShape) {
      SelectionHandleShape.circular => PdfSelectionHandleShape.circular,
      SelectionHandleShape.triangular => PdfSelectionHandleShape.triangular,
      SelectionHandleShape.square => PdfSelectionHandleShape.square,
    };
    return PdfSelectionBehavior.resolve(
      advancedSelection: settings.viewerAdvancedSelection,
      forceAdvanced: isMobilePlatform,
      handleShape: handleShape,
    );
  }

  void _syncSelectionBehavior() {
    final next = _readSelectionBehavior();
    if (next == _selectionBehavior.value) return;
    _selectionBehavior.value = next;
  }

  DrawingBarSide _readDrawingBarSide() {
    return switch (_settingsController.settings.viewerDrawingBarSide) {
      ViewerDrawingBarSide.left => DrawingBarSide.left,
      ViewerDrawingBarSide.right => DrawingBarSide.right,
    };
  }

  void _syncDrawingBarSide() {
    final next = _readDrawingBarSide();
    if (next == _drawingBarSide.value) return;
    _drawingBarSide.value = next;
  }

  @override
  void dispose() {
    if (_ownsHistory) _history.dispose();
    if (_ownsAnnotations) _annotations.dispose();
    if (_ownsMarkings) _markings.dispose();
    if (widget.drawings == null) _drawings.dispose();
    if (_ownsLibrary) _library.dispose();
    _pdfSearch?.dispose();
    if (_ownsDiscovery) _discoveryController?.dispose();
    _settingsController.removeListener(_syncPerformanceConfig);
    _settingsController.removeListener(_syncMouseScrollAmount);
    _settingsController.removeListener(_syncContextMenuFollowsPdf);
    _settingsController.removeListener(_syncChooseColorBeforeMarking);
    _settingsController.removeListener(_syncOverlayAppearance);
    _settingsController.removeListener(_syncSelectionBehavior);
    _settingsController.removeListener(_syncDrawingBarSide);
    _performanceConfig.dispose();
    _mouseScrollAmount.dispose();
    _contextMenuFollowsPdf.dispose();
    _chooseColorBeforeMarking.dispose();
    _overlayAppearance.dispose();
    _selectionBehavior.dispose();
    _drawingBarSide.dispose();
    final updateController = _updateController;
    if (updateController != null) {
      updateController.removeListener(_onUpdateChanged);
      if (_ownsUpdateController) updateController.dispose();
    }
    if (_ownsSettings) _settingsController.dispose();
    super.dispose();
  }

  ThemeData _buildTheme(Brightness brightness) {
    final accent = _settingsController.settings.accentColor;
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: Color(accent.argb),
        brightness: brightness,
        // O tonalSpot padrão força croma mínimo e transforma o cinza em ciano.
        dynamicSchemeVariant: accent == AppAccentColor.gray
            ? DynamicSchemeVariant.fidelity
            : DynamicSchemeVariant.tonalSpot,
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
    final app = ListenableBuilder(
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
            library: _library,
            settingsController: _settingsController,
            discoveryController: _discoveryController,
            onOpenPdf: _pagesController.openPdf,
            onOpenRecent: _pagesController.openRecent,
            onOpenLibraryDocument: _pagesController.openLibraryDocument,
            onOpenDiscoveredPdf: _pagesController.openDiscoveredPdf,
            onOpenSettings: _pagesController.openSettings,
          ),
        );
      },
    );
    final pdfSearch = _pdfSearch;
    final content = pdfSearch == null
        ? app
        : PdfSearchScope(coordinator: pdfSearch, child: app);
    final updateController = _updateController;
    if (updateController == null) return content;
    return UpdateScope(controller: updateController, child: content);
  }
}
