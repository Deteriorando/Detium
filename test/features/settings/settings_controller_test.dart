import 'package:flutter_test/flutter_test.dart';

import 'package:detium/features/settings/domain/app_settings.dart';
import 'package:detium/features/settings/domain/settings_controller.dart';
import 'package:detium/features/settings/domain/settings_repository.dart';

class _MemorySettingsRepository implements SettingsRepository {
  _MemorySettingsRepository([this.stored]);

  AppSettings? stored;
  int saves = 0;

  @override
  Future<AppSettings?> load() async => stored;

  @override
  Future<void> save(AppSettings settings) async {
    saves++;
    stored = settings;
  }

  @override
  Future<void> close() async {}
}

void main() {
  test('carrega as preferências persistidas', () async {
    final repository = _MemorySettingsRepository(
      const AppSettings(
        themeMode: AppThemeMode.dark,
        accentColor: AppAccentColor.orange,
      ),
    );
    final controller = SettingsController(repository: repository);
    addTearDown(controller.dispose);

    expect(controller.isLoading, isTrue);
    await controller.load();

    expect(controller.isLoading, isFalse);
    expect(controller.settings.themeMode, AppThemeMode.dark);
    expect(controller.settings.accentColor, AppAccentColor.orange);
  });

  test('altera e persiste cada preferência', () async {
    final repository = _MemorySettingsRepository();
    final controller = SettingsController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();

    var notifications = 0;
    controller.addListener(() => notifications++);

    await controller.setThemeMode(AppThemeMode.system);
    await controller.setAccentColor(AppAccentColor.purple);
    await controller.setViewerStartWithSelection(true);
    await controller.setViewerOpenAnnotationsOnStart(true);
    await controller.setViewerHighlightColor(ViewerHighlightColor.green);
    await controller.setViewerMouseScrollAmount(0.55);
    await controller.setViewerContextMenuPosition(
      ViewerContextMenuPosition.followsPdf,
    );

    expect(notifications, 7);
    expect(controller.settings.themeMode, AppThemeMode.system);
    expect(controller.settings.accentColor, AppAccentColor.purple);
    expect(controller.settings.viewerStartWithSelection, isTrue);
    expect(controller.settings.viewerOpenAnnotationsOnStart, isTrue);
    expect(
      controller.settings.viewerHighlightColor,
      ViewerHighlightColor.green,
    );
    expect(controller.settings.viewerMouseScrollAmount, 0.6);
    expect(
      controller.settings.viewerContextMenuPosition,
      ViewerContextMenuPosition.followsPdf,
    );
    expect(repository.stored, controller.settings);
  });

  test('não persiste quando o valor não muda', () async {
    final repository = _MemorySettingsRepository();
    final controller = SettingsController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();

    await controller.setThemeMode(AppThemeMode.light);

    expect(repository.saves, 0);
  });

  test('rolagem do mouse ignora valores fora da faixa', () async {
    final repository = _MemorySettingsRepository();
    final controller = SettingsController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();

    await controller.setViewerMouseScrollAmount(2.0);
    await controller.setViewerMouseScrollAmount(0.05);
    expect(
      controller.settings.viewerMouseScrollAmount,
      AppSettings.defaultViewerMouseScrollAmount,
    );
    expect(repository.saves, 0);
  });

  test('altera, valida e persiste o desfoque global', () async {
    final repository = _MemorySettingsRepository();
    final controller = SettingsController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();

    var notifications = 0;
    controller.addListener(() => notifications++);

    await controller.setBlurUseGlobal(true);
    await controller.setGlobalBlur(10.6);

    expect(notifications, 2);
    expect(controller.settings.blurUseGlobal, isTrue);
    expect(controller.settings.globalBlur, 11.0);
    for (final component in TransparentComponent.values) {
      expect(controller.settings.blurOf(component), 11.0);
    }
    expect(repository.stored, controller.settings);

    await controller.setGlobalBlur(33);
    await controller.setGlobalBlur(-1);
    expect(notifications, 2);
    expect(controller.settings.globalBlur, 11.0);

    await controller.setBlurUseGlobal(false);
    expect(notifications, 3);
    expect(
      controller.settings.blurOf(TransparentComponent.floatingToolbar),
      16.0,
    );
    expect(
      controller.settings.blurOf(TransparentComponent.performancePanel),
      0.0,
    );
  });

  test('altera, arredonda e persiste o desfoque por componente', () async {
    final repository = _MemorySettingsRepository();
    final controller = SettingsController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();

    var notifications = 0;
    controller.addListener(() => notifications++);

    await controller.setComponentBlur(
      TransparentComponent.floatingToolbar,
      8.4,
    );
    await controller.setComponentBlur(TransparentComponent.selectionMenu, 12.6);

    expect(notifications, 2);
    expect(
      controller.settings.blurOf(TransparentComponent.floatingToolbar),
      8.0,
    );
    expect(
      controller.settings.blurOf(TransparentComponent.selectionMenu),
      13.0,
    );
    expect(repository.stored, controller.settings);

    await controller.setComponentBlur(
      TransparentComponent.performancePanel,
      33,
    );
    await controller.setComponentBlur(
      TransparentComponent.performancePanel,
      -1,
    );
    expect(notifications, 2);
    expect(
      controller.settings.blurOf(TransparentComponent.performancePanel),
      0.0,
    );
  });

  test(
    'altera e persiste raio dos cartões, seleção avançada e alças',
    () async {
      final repository = _MemorySettingsRepository();
      final controller = SettingsController(repository: repository);
      addTearDown(controller.dispose);
      await controller.load();

      var notifications = 0;
      controller.addListener(() => notifications++);

      await controller.setAutoPdfSearchEnabled(true);
      expect(controller.settings.autoPdfSearchEnabled, isTrue);
      await controller.setAutoPdfSearchEnabled(false);
      expect(controller.settings.autoPdfSearchEnabled, isFalse);

      await controller.setPdfCardCornerRadius(18.4);
      expect(controller.settings.pdfCardCornerRadius, 18.0);
      await controller.setPdfCardCornerRadius(25);
      await controller.setPdfCardCornerRadius(-1);
      expect(controller.settings.pdfCardCornerRadius, 18.0);

      await controller.setViewerAdvancedSelection(true);
      await controller.setSelectionHandleShape(SelectionHandleShape.square);
      expect(controller.settings.viewerAdvancedSelection, isTrue);
      expect(
        controller.settings.selectionHandleShape,
        SelectionHandleShape.square,
      );
      expect(notifications, 5);
      expect(repository.stored, controller.settings);
    },
  );

  test('altera e persiste o lado da barra de pintura', () async {
    final repository = _MemorySettingsRepository();
    final controller = SettingsController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();

    var notifications = 0;
    controller.addListener(() => notifications++);

    expect(controller.settings.viewerDrawingBarSide, ViewerDrawingBarSide.left);
    await controller.setViewerDrawingBarSide(ViewerDrawingBarSide.right);

    expect(notifications, 1);
    expect(
      controller.settings.viewerDrawingBarSide,
      ViewerDrawingBarSide.right,
    );
    expect(repository.stored, controller.settings);

    await controller.setViewerDrawingBarSide(ViewerDrawingBarSide.right);
    expect(notifications, 1);
    expect(repository.saves, 1);
  });

  test(
    'administra diretórios de descoberta preservando ordem e unicidade',
    () async {
      final repository = _MemorySettingsRepository();
      final controller = SettingsController(repository: repository);
      addTearDown(controller.dispose);
      await controller.load();

      await controller.addDiscoveryDirectory(
        '/documentos/estudos',
        recursive: true,
      );
      await controller.addDiscoveryDirectory('/downloads');
      await controller.addDiscoveryDirectory(
        '/documentos/../documentos/estudos',
        recursive: false,
      );
      await controller.addDiscoveryDirectory('   ');

      expect(controller.settings.discoveryDirectories, const [
        DiscoveryDirectory(path: '/documentos/estudos', recursive: false),
        DiscoveryDirectory(path: '/downloads', recursive: false),
      ]);

      await controller.setDiscoveryDirectoryRecursive(
        '/downloads',
        recursive: true,
      );
      expect(controller.settings.discoveryDirectories.last.recursive, isTrue);

      await controller.removeDiscoveryDirectory('/documentos/estudos');
      expect(controller.settings.discoveryDirectories, const [
        DiscoveryDirectory(path: '/downloads', recursive: true),
      ]);
      expect(repository.stored, controller.settings);
    },
  );

  test('altera e persiste preferências de depuração', () async {
    final repository = _MemorySettingsRepository();
    final controller = SettingsController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();

    var notifications = 0;
    controller.addListener(() => notifications++);

    await controller.setDebugEnabled(true);
    await controller.setDebugRefreshIntervalMs(500);
    await controller.setDebugShowFps(false);
    await controller.setDebugShowPageLoad(false);
    await controller.setDebugShowMemory(false);
    await controller.setDebugShowStorage(false);

    expect(notifications, 6);
    expect(controller.settings.debugEnabled, isTrue);
    expect(controller.settings.debugRefreshIntervalMs, 500);
    expect(controller.settings.debugShowFps, isFalse);
    expect(controller.settings.debugShowPageLoad, isFalse);
    expect(controller.settings.debugShowMemory, isFalse);
    expect(controller.settings.debugShowStorage, isFalse);
    expect(repository.stored, controller.settings);

    // Intervalo fora das opções é ignorado.
    await controller.setDebugRefreshIntervalMs(1234);
    expect(controller.settings.debugRefreshIntervalMs, 500);
    expect(notifications, 6);
  });

  test('restaura os padrões', () async {
    final repository = _MemorySettingsRepository(
      const AppSettings(
        themeMode: AppThemeMode.dark,
        accentColor: AppAccentColor.teal,
        viewerStartWithSelection: true,
        viewerOpenAnnotationsOnStart: true,
        viewerHighlightColor: ViewerHighlightColor.pink,
        viewerContextMenuPosition: ViewerContextMenuPosition.followsPdf,
      ),
    );
    final controller = SettingsController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();

    await controller.reset();

    expect(controller.settings, const AppSettings());
    expect(repository.stored, const AppSettings());
  });
}
