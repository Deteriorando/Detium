import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:detium/app/app.dart';
import 'package:detium/core/platform/app_platform.dart';
import 'package:detium/features/history/data/in_memory_history_repository.dart';
import 'package:detium/features/history/domain/reading_history.dart';
import 'package:detium/features/settings/domain/app_settings.dart';
import 'package:detium/features/settings/domain/settings_controller.dart';
import 'package:detium/features/settings/domain/settings_repository.dart';
import 'package:detium/features/settings/presentation/settings_page.dart';
import 'package:detium/features/settings/presentation/viewer_settings_page.dart';
import 'package:detium/features/viewer/domain/pdf_engine.dart';
import 'package:detium/features/viewer/presentation/widgets/viewer_app_bar.dart';

class _MemorySettingsRepository implements SettingsRepository {
  AppSettings? stored;

  @override
  Future<AppSettings?> load() async => stored;

  @override
  Future<void> save(AppSettings settings) async => stored = settings;

  @override
  Future<void> close() async {}
}

Future<SettingsController> _controller() async {
  final controller = SettingsController(
    repository: _MemorySettingsRepository(),
  );
  await controller.load();
  return controller;
}

void main() {
  testWidgets('tela App altera tema, cor de destaque e restaura padrões', (
    tester,
  ) async {
    final controller = await _controller();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: SettingsPage(controller: controller)),
    );

    expect(find.text('Configurações'), findsOneWidget);
    expect(find.byType(TabBar), findsOneWidget);
    expect(find.byKey(const ValueKey('settings-tab-general')), findsOneWidget);
    expect(find.byKey(const ValueKey('settings-tab-about')), findsOneWidget);
    expect(find.text('Aparência'), findsOneWidget);
    expect(find.text('Sobre o aplicativo'), findsNothing);
    expect(find.text('Cor de destaque'), findsOneWidget);
    expect(find.text('Arredondamento dos cartões de PDF'), findsOneWidget);

    final radiusSlider = tester.widget<Slider>(
      find.byKey(const ValueKey('pdf-card-corner-radius-slider')),
    );
    expect(radiusSlider.value, AppSettings.defaultPdfCardCornerRadius);
    radiusSlider.onChanged!(18);
    await tester.pump();
    expect(controller.settings.pdfCardCornerRadius, 18.0);
    expect(find.text('18 px'), findsOneWidget);

    await tester.tap(find.text('Escuro'));
    await tester.pump();
    expect(controller.settings.themeMode, AppThemeMode.dark);

    await tester.tap(find.byKey(const ValueKey('accent-green')));
    await tester.pump();
    expect(controller.settings.accentColor, AppAccentColor.green);

    await tester.ensureVisible(find.byKey(const ValueKey('reset-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('reset-settings')));
    await tester.pump();
    expect(controller.settings, const AppSettings());
  });

  testWidgets('tela App mostra informações do app no desktop e no mobile', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final family in AppPlatformFamily.values) {
      setDebugAppPlatformFamily(family);
      final controller = await _controller();

      await tester.pumpWidget(
        MaterialApp(
          home: SettingsPage(key: ValueKey(family), controller: controller),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Aparência'), findsOneWidget);
      expect(find.text('Sobre o aplicativo'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('settings-tab-about')));
      await tester.pumpAndSettle();

      expect(find.text('Sobre o aplicativo'), findsOneWidget);
      expect(find.byKey(const ValueKey('about-version')), findsOneWidget);
      expect(find.byKey(const ValueKey('about-creator')), findsOneWidget);
      expect(find.byKey(const ValueKey('about-text')), findsOneWidget);
      expect(find.text('Aparência'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
    }
    setDebugAppPlatformFamily(null);
  });

  testWidgets('tela App abre a tela separada do visualizador', (tester) async {
    final controller = await _controller();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: SettingsPage(controller: controller)),
    );

    expect(find.text('Visualizador'), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(const ValueKey('open-viewer-settings')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-viewer-settings')));
    await tester.pumpAndSettle();

    expect(find.byType(ViewerSettingsPage), findsOneWidget);
    expect(find.text('Configurações do visualizador'), findsOneWidget);
  });

  testWidgets('tela App configura diretórios de pesquisa no desktop', (
    tester,
  ) async {
    setDebugAppPlatformFamily(AppPlatformFamily.desktop);
    addTearDown(() => setDebugAppPlatformFamily(null));
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = await _controller();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: SettingsPage(
          controller: controller,
          pickDirectory: () async => '/escolhido',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('auto-pdf-search')), findsOneWidget);
    expect(find.text('Diretórios de pesquisa'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('discovery-no-directories')),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey('discovery-directory-path')),
      '/docs',
    );
    await tester.tap(find.byKey(const ValueKey('add-discovery-directory')));
    await tester.pumpAndSettle();
    expect(controller.settings.discoveryDirectories.single.path, '/docs');

    await tester.tap(find.byKey(const ValueKey('pick-discovery-directory')));
    await tester.pumpAndSettle();
    expect(controller.settings.discoveryDirectories.map((d) => d.path), [
      '/docs',
      '/escolhido',
    ]);

    final recursiveSwitch = find.byKey(
      const ValueKey('discovery-directory-recursive-/docs'),
    );
    await tester.ensureVisible(recursiveSwitch);
    await tester.pumpAndSettle();
    await tester.tap(recursiveSwitch);
    await tester.pumpAndSettle();
    expect(controller.settings.discoveryDirectories.first.recursive, isTrue);

    await tester.tap(find.byTooltip('Remover diretório').first);
    await tester.pumpAndSettle();
    expect(controller.settings.discoveryDirectories.single.path, '/escolhido');
  });

  testWidgets('tela App oculta diretórios de pesquisa no celular', (
    tester,
  ) async {
    setDebugAppPlatformFamily(AppPlatformFamily.mobile);
    addTearDown(() => setDebugAppPlatformFamily(null));
    final controller = await _controller();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: SettingsPage(controller: controller)),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('auto-pdf-search')), findsOneWidget);
    expect(find.text('Busca automática de PDFs'), findsOneWidget);
    expect(find.text('Diretórios de pesquisa'), findsNothing);
    expect(
      find.byKey(const ValueKey('discovery-directory-path')),
      findsNothing,
    );
  });

  testWidgets('tela do visualizador ajusta abertura e cor do marca-texto', (
    tester,
  ) async {
    final controller = await _controller();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: ViewerSettingsPage(controller: controller)),
    );

    expect(find.text('Ao abrir um documento'), findsOneWidget);
    expect(find.text('Menu de contexto'), findsOneWidget);
    expect(find.text('Rolagem com o mouse'), findsOneWidget);
    expect(find.text('Marca-texto'), findsOneWidget);
    expect(find.text('Personalização avançada'), findsOneWidget);
    expect(find.text('Barra de pintura'), findsNothing);
    expect(find.byKey(const ValueKey('drawing-bar-side')), findsNothing);
    expect(find.text('Seleção de texto'), findsOneWidget);
    expect(find.text('Seleção avançada'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('viewer-advanced-selection')),
      findsOneWidget,
    );
    expect(find.text('Alças de seleção de texto'), findsNothing);
    expect(find.byKey(const ValueKey('selection-handle-shape')), findsNothing);

    expect(
      controller.settings.viewerContextMenuPosition,
      ViewerContextMenuPosition.fixedOnScreen,
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('viewer-context-menu-position')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('context-menu-followsPdf')));
    await tester.pump();
    expect(
      controller.settings.viewerContextMenuPosition,
      ViewerContextMenuPosition.followsPdf,
    );
    await tester.tap(find.byKey(const ValueKey('context-menu-fixedOnScreen')));
    await tester.pump();
    expect(
      controller.settings.viewerContextMenuPosition,
      ViewerContextMenuPosition.fixedOnScreen,
    );

    await tester.ensureVisible(
      find.byKey(const ValueKey('viewer-start-with-selection')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('viewer-start-with-selection')));
    await tester.pump();
    expect(controller.settings.viewerStartWithSelection, isTrue);

    await tester.tap(find.byKey(const ValueKey('viewer-open-annotations')));
    await tester.pump();
    expect(controller.settings.viewerOpenAnnotationsOnStart, isTrue);

    await tester.ensureVisible(find.byKey(const ValueKey('highlight-green')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('highlight-green')));
    await tester.pump();
    expect(
      controller.settings.viewerHighlightColor,
      ViewerHighlightColor.green,
    );

    final slider = tester.widget<Slider>(
      find.byKey(const ValueKey('viewer-mouse-scroll-slider')),
    );
    expect(slider.value, 0.4);
    slider.onChanged!(0.5);
    await tester.pump();
    expect(controller.settings.viewerMouseScrollAmount, 0.5);
    expect(
      find.byKey(const ValueKey('viewer-mouse-scroll-value')),
      findsOneWidget,
    );
    expect(find.text('50%'), findsOneWidget);
  });

  testWidgets('tela do visualizador ativa a seleção avançada no desktop', (
    tester,
  ) async {
    setDebugAppPlatformFamily(AppPlatformFamily.desktop);
    addTearDown(() => setDebugAppPlatformFamily(null));
    final controller = await _controller();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: ViewerSettingsPage(controller: controller)),
    );

    final switchFinder = find.byKey(
      const ValueKey('viewer-advanced-selection'),
    );
    await tester.ensureVisible(switchFinder);
    await tester.pumpAndSettle();
    expect(controller.settings.viewerAdvancedSelection, isFalse);
    expect(find.text('Menu de contexto'), findsOneWidget);
    expect(find.text('Alças de seleção de texto'), findsNothing);

    await tester.tap(switchFinder);
    await tester.pumpAndSettle();
    expect(controller.settings.viewerAdvancedSelection, isTrue);
    expect(find.text('Menu de contexto'), findsNothing);
    expect(find.text('Alças de seleção de texto'), findsOneWidget);
    final handlesFinder = find.byKey(const ValueKey('selection-handle-shape'));
    await tester.ensureVisible(handlesFinder);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('selection-handle-triangular')));
    await tester.pump();
    expect(
      controller.settings.selectionHandleShape,
      SelectionHandleShape.triangular,
    );

    await tester.ensureVisible(switchFinder);
    await tester.pumpAndSettle();
    await tester.tap(switchFinder);
    await tester.pumpAndSettle();
    expect(controller.settings.viewerAdvancedSelection, isFalse);
    expect(find.text('Menu de contexto'), findsOneWidget);
    expect(find.text('Alças de seleção de texto'), findsNothing);
  });

  testWidgets('tela do visualizador oculta opções de desktop no celular', (
    tester,
  ) async {
    setDebugAppPlatformFamily(AppPlatformFamily.mobile);
    addTearDown(() => setDebugAppPlatformFamily(null));
    final controller = await _controller();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: ViewerSettingsPage(controller: controller)),
    );

    expect(find.text('Ao abrir um documento'), findsOneWidget);
    expect(find.text('Marca-texto'), findsOneWidget);
    expect(find.text('Menu de contexto'), findsNothing);
    expect(find.text('Rolagem com o mouse'), findsNothing);
    expect(find.text('Barra de pintura'), findsOneWidget);
    expect(find.byKey(const ValueKey('drawing-bar-side')), findsOneWidget);
    expect(find.text('Alças de seleção de texto'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('selection-handle-shape')),
      findsOneWidget,
    );
    expect(find.text('Seleção avançada'), findsNothing);
    expect(
      find.byKey(const ValueKey('viewer-advanced-selection')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('viewer-context-menu-position')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('viewer-mouse-scroll-slider')),
      findsNothing,
    );

    await tester.ensureVisible(find.byKey(const ValueKey('drawing-bar-side')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('drawing-bar-side-right')));
    await tester.pump();
    expect(
      controller.settings.viewerDrawingBarSide,
      ViewerDrawingBarSide.right,
    );

    await tester.ensureVisible(
      find.byKey(const ValueKey('selection-handle-shape')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('selection-handle-square')));
    await tester.pump();
    expect(
      controller.settings.selectionHandleShape,
      SelectionHandleShape.square,
    );
  });

  testWidgets('tela do visualizador ajusta o desfoque dos componentes', (
    tester,
  ) async {
    final controller = await _controller();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: ViewerSettingsPage(controller: controller)),
    );

    expect(find.text('Desfoque dos componentes'), findsOneWidget);
    final sliderFinder = find.descendant(
      of: find.byKey(const ValueKey('blur-floatingToolbar')),
      matching: find.byType(Slider),
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('blur-floatingToolbar')),
    );
    await tester.pumpAndSettle();

    final slider = tester.widget<Slider>(sliderFinder);
    expect(slider.value, 16.0);
    expect(slider.min, 0.0);
    expect(slider.max, 32.0);
    slider.onChanged!(8);
    await tester.pump();

    expect(
      controller.settings.blurOf(TransparentComponent.floatingToolbar),
      8.0,
    );
    expect(find.text('8 px'), findsOneWidget);
  });

  testWidgets('tela do visualizador alterna o desfoque global e local', (
    tester,
  ) async {
    final controller = await _controller();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: ViewerSettingsPage(controller: controller)),
    );

    final switchFinder = find.byKey(const ValueKey('blur-use-global'));
    await tester.ensureVisible(switchFinder);
    await tester.pumpAndSettle();
    expect(controller.settings.blurUseGlobal, isFalse);
    expect(find.byKey(const ValueKey('blur-floatingToolbar')), findsOneWidget);
    expect(find.byKey(const ValueKey('blur-global')), findsNothing);

    await tester.tap(switchFinder);
    await tester.pump();
    expect(controller.settings.blurUseGlobal, isTrue);
    expect(find.byKey(const ValueKey('blur-global')), findsOneWidget);
    expect(find.byKey(const ValueKey('blur-floatingToolbar')), findsNothing);

    final slider = tester.widget<Slider>(
      find.descendant(
        of: find.byKey(const ValueKey('blur-global')),
        matching: find.byType(Slider),
      ),
    );
    expect(slider.value, 16.0);
    slider.onChanged!(6);
    await tester.pump();

    expect(controller.settings.globalBlur, 6.0);
    for (final component in TransparentComponent.values) {
      expect(controller.settings.blurOf(component), 6.0);
    }
    expect(find.text('6 px'), findsOneWidget);

    await tester.tap(switchFinder);
    await tester.pump();
    expect(controller.settings.blurUseGlobal, isFalse);
    expect(find.byKey(const ValueKey('blur-floatingToolbar')), findsOneWidget);
  });

  testWidgets('AppBar do visualizador aciona a tela de configurações', (
    tester,
  ) async {
    final engine = PdfEngine();
    addTearDown(engine.dispose);
    final annotationsOpen = ValueNotifier<bool>(false);
    addTearDown(annotationsOpen.dispose);
    var opened = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: ViewerAppBar(
            engine: engine,
            annotationsOpen: annotationsOpen,
            onOpenSettings: () => opened++,
          ),
        ),
      ),
    );

    expect(find.byTooltip('Configurações do visualizador'), findsOneWidget);
    final settingsButton = tester.widget<IconButton>(
      find.byKey(const ValueKey('viewer-settings')),
    );
    final annotationsButton = tester.widget<IconButton>(
      find.byKey(const ValueKey('toggle-annotations')),
    );
    for (final button in [settingsButton, annotationsButton]) {
      final style = button.style!;
      expect(style.fixedSize?.resolve(<WidgetState>{}), const Size(40, 40));
      final shape = style.shape?.resolve(<WidgetState>{});
      expect(shape, isA<RoundedRectangleBorder>());
      expect(
        (shape! as RoundedRectangleBorder).borderRadius,
        BorderRadius.circular(10),
      );
    }

    await tester.tap(find.byKey(const ValueKey('viewer-settings')));
    await tester.pump();

    expect(opened, 1);
  });

  testWidgets('tela App controla o modo de depuração e suas métricas', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = await _controller();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: SettingsPage(controller: controller)),
    );
    await tester.pumpAndSettle();

    expect(controller.settings.debugEnabled, isFalse);
    await tester.tap(find.byKey(const ValueKey('debug-enabled')));
    await tester.pump();
    expect(controller.settings.debugEnabled, isTrue);

    await tester.tap(find.byKey(const ValueKey('debug-refresh-interval')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2 s').last);
    await tester.pumpAndSettle();
    expect(controller.settings.debugRefreshIntervalMs, 2000);

    await tester.tap(find.byKey(const ValueKey('debug-show-fps')));
    await tester.pump();
    expect(controller.settings.debugShowFps, isFalse);

    await tester.tap(find.byKey(const ValueKey('debug-show-page-load')));
    await tester.pump();
    expect(controller.settings.debugShowPageLoad, isFalse);

    await tester.tap(find.byKey(const ValueKey('debug-show-memory')));
    await tester.pump();
    expect(controller.settings.debugShowMemory, isFalse);

    await tester.tap(find.byKey(const ValueKey('debug-show-storage')));
    await tester.pump();
    expect(controller.settings.debugShowStorage, isFalse);
  });

  testWidgets('Home abre as configurações e o tema é aplicado', (tester) async {
    final controller = await _controller();
    addTearDown(controller.dispose);
    final history = ReadingHistory(
      repository: InMemoryReadingHistoryRepository(),
    );
    addTearDown(history.dispose);
    await history.load();

    await tester.pumpWidget(
      DetiumApp(
        history: history,
        settings: controller,
        pickDirectory: () async => '/via-config',
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('open-settings')));
    await tester.pumpAndSettle();

    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.byType(ViewerSettingsPage), findsNothing);

    await tester.tap(find.text('Escuro'));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    expect(controller.settings.themeMode, AppThemeMode.dark);

    await tester.ensureVisible(
      find.byKey(const ValueKey('pick-discovery-directory')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('pick-discovery-directory')));
    await tester.pumpAndSettle();
    expect(controller.settings.discoveryDirectories.single.path, '/via-config');
  });

  testWidgets('cor cinza gera tema neutro em claro e escuro', (tester) async {
    final repository = _MemorySettingsRepository()
      ..stored = const AppSettings(accentColor: AppAccentColor.gray);
    final controller = SettingsController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();
    final history = ReadingHistory(
      repository: InMemoryReadingHistoryRepository(),
    );
    addTearDown(history.dispose);
    await history.load();

    await tester.pumpWidget(DetiumApp(history: history, settings: controller));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    for (final scheme in [app.theme!.colorScheme, app.darkTheme!.colorScheme]) {
      final primary = scheme.primary.toARGB32();
      final red = (primary >> 16) & 0xFF;
      final green = (primary >> 8) & 0xFF;
      final blue = primary & 0xFF;
      final maxChannel = [red, green, blue].reduce((a, b) => a > b ? a : b);
      final minChannel = [red, green, blue].reduce((a, b) => a < b ? a : b);
      expect(maxChannel - minChannel, lessThanOrEqualTo(8));
    }
  });
}
