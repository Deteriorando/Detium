import 'dart:async';
import 'dart:io' show Platform;

import 'package:material_ui/material_ui.dart';

import '../core/platform/app_capabilities.dart';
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
import '../features/drawing/domain/drawing_controller.dart';
import '../features/markings/data/markings_repository_factory.dart';
import '../features/markings/domain/marking.dart';
import '../features/markings/domain/markings_controller.dart';
import '../features/settings/data/settings_repository_factory.dart';
import '../features/settings/domain/settings_controller.dart';
import '../features/viewer/data/pdf_file_picker.dart';
import '../features/viewer/domain/pdf_selection.dart';
import '../features/update/data/github_release_client.dart';
import '../features/update/data/update_downloader.dart';
import '../features/update/data/update_platform_factory.dart';
import '../features/update/domain/update_controller.dart';
import 'app_theme.dart';
import 'controllers/annotations_markings_orchestrator.dart';
import 'controllers/app_pages_controller.dart';
import 'controllers/reading_history_recorder.dart';
import 'controllers/update_prompt_coordinator.dart';
import 'controllers/viewer_settings_bindings.dart';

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
  late final ViewerSettingsBindings _viewerBindings;
  late final ReadingHistoryRecorder _historyRecorder;
  late final AnnotationsMarkingsOrchestrator _annotationsOrchestrator;
  late final AppPagesController _pagesController;
  UpdateController? _updateController;
  bool _ownsUpdateController = false;
  UpdatePromptCoordinator? _updatePrompt;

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

    _viewerBindings = ViewerSettingsBindings(_settingsController);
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
      performanceConfig: _viewerBindings.performanceConfig,
      mouseScrollAmount: _viewerBindings.mouseScrollAmount,
      contextMenuFollowsPdf: _viewerBindings.contextMenuFollowsPdf,
      chooseColorBeforeMarking: _viewerBindings.chooseColorBeforeMarking,
      overlayAppearance: _viewerBindings.overlayAppearance,
      selectionBehavior: _viewerBindings.selectionBehavior,
      drawingBarSide: _viewerBindings.drawingBarSide,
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
    _updatePrompt = UpdatePromptCoordinator(
      controller: updateController,
      navigatorKey: _pagesController.navigatorKey,
      isMounted: () => mounted,
    )..attach();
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

  @override
  void dispose() {
    if (_ownsHistory) _history.dispose();
    if (_ownsAnnotations) _annotations.dispose();
    if (_ownsMarkings) _markings.dispose();
    if (widget.drawings == null) _drawings.dispose();
    if (_ownsLibrary) _library.dispose();
    _pdfSearch?.dispose();
    if (_ownsDiscovery) _discoveryController?.dispose();
    _viewerBindings.dispose();
    _updatePrompt?.dispose();
    final updateController = _updateController;
    if (updateController != null && _ownsUpdateController) {
      updateController.dispose();
    }
    if (_ownsSettings) _settingsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = ListenableBuilder(
      listenable: _settingsController,
      builder: (context, _) {
        final settings = _settingsController.settings;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Detium',
          navigatorKey: _pagesController.navigatorKey,
          theme: buildAppTheme(settings, Brightness.light),
          darkTheme: buildAppTheme(settings, Brightness.dark),
          themeMode: appThemeMode(settings),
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
