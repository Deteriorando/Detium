import 'package:flutter_test/flutter_test.dart';

import 'package:detium/features/markings/domain/marking.dart';
import 'package:detium/features/settings/domain/app_settings.dart';

void main() {
  test('padrões do app', () {
    const settings = AppSettings();

    expect(settings.themeMode, AppThemeMode.light);
    expect(settings.accentColor, AppAccentColor.blue);
    expect(
      settings.pdfCardCornerRadius,
      AppSettings.defaultPdfCardCornerRadius,
    );
    expect(settings.discoveryDirectories, isEmpty);
    expect(settings.autoPdfSearchEnabled, isFalse);
    expect(settings.selectionHandleShape, SelectionHandleShape.circular);
    expect(settings.viewerAdvancedSelection, isFalse);
    expect(settings.viewerDrawingBarSide, ViewerDrawingBarSide.left);
    expect(settings.viewerStartWithSelection, isFalse);
    expect(settings.viewerOpenAnnotationsOnStart, isFalse);
    expect(settings.viewerHighlightColor, ViewerHighlightColor.yellow);
    expect(settings.viewerMouseScrollAmount, 0.4);
    expect(
      settings.viewerContextMenuPosition,
      ViewerContextMenuPosition.fixedOnScreen,
    );
    expect(settings.componentBlur, isEmpty);
    expect(settings.blurUseGlobal, isFalse);
    expect(settings.globalBlur, 16.0);
    expect(settings.blurOf(TransparentComponent.floatingToolbar), 16.0);
    expect(settings.blurOf(TransparentComponent.performancePanel), 0.0);
    expect(settings.blurOf(TransparentComponent.selectionMenu), 0.0);
    expect(settings.blurOf(TransparentComponent.annotationsPanel), 0.0);
    expect(settings.debugEnabled, isFalse);
    expect(settings.debugRefreshIntervalMs, 1000);
    expect(settings.debugShowFps, isTrue);
    expect(settings.debugShowPageLoad, isTrue);
    expect(settings.debugShowMemory, isTrue);
    expect(settings.debugShowStorage, isTrue);
  });

  test('copyWith preserva campos não informados', () {
    const settings = AppSettings(
      themeMode: AppThemeMode.dark,
      accentColor: AppAccentColor.teal,
      viewerStartWithSelection: true,
      viewerOpenAnnotationsOnStart: true,
      viewerHighlightColor: ViewerHighlightColor.pink,
      viewerMouseScrollAmount: 0.6,
      viewerContextMenuPosition: ViewerContextMenuPosition.followsPdf,
    );

    expect(
      settings.copyWith(themeMode: AppThemeMode.system).accentColor,
      AppAccentColor.teal,
    );
    expect(
      settings.copyWith(accentColor: AppAccentColor.orange).themeMode,
      AppThemeMode.dark,
    );
    expect(
      settings
          .copyWith(viewerHighlightColor: ViewerHighlightColor.green)
          .viewerStartWithSelection,
      isTrue,
    );
    expect(
      settings
          .copyWith(
            viewerContextMenuPosition: ViewerContextMenuPosition.fixedOnScreen,
          )
          .viewerContextMenuPosition,
      ViewerContextMenuPosition.fixedOnScreen,
    );
  });

  test('JSON preserva todas as preferências', () {
    const settings = AppSettings(
      themeMode: AppThemeMode.system,
      accentColor: AppAccentColor.purple,
      pdfCardCornerRadius: 18,
      discoveryDirectories: [
        DiscoveryDirectory(path: '/documentos/estudos', recursive: true),
        DiscoveryDirectory(path: '/downloads', recursive: false),
      ],
      autoPdfSearchEnabled: true,
      selectionHandleShape: SelectionHandleShape.triangular,
      viewerAdvancedSelection: true,
      viewerDrawingBarSide: ViewerDrawingBarSide.right,
      viewerStartWithSelection: true,
      viewerOpenAnnotationsOnStart: true,
      viewerHighlightColor: ViewerHighlightColor.blue,
      viewerMouseScrollAmount: 0.8,
      viewerContextMenuPosition: ViewerContextMenuPosition.followsPdf,
      debugEnabled: true,
      debugRefreshIntervalMs: 2000,
      debugShowFps: false,
      debugShowPageLoad: false,
      debugShowMemory: false,
      debugShowStorage: false,
    );

    expect(AppSettings.fromJson(settings.toJson()), settings);
    expect(settings.toJson()['themeMode'], 'system');
    expect(settings.toJson()['accentColor'], 'purple');
    expect(settings.toJson()['pdfCardCornerRadius'], 18);
    expect(settings.toJson()['discoveryDirectories'], [
      {'path': '/documentos/estudos', 'recursive': true},
      {'path': '/downloads', 'recursive': false},
    ]);
    expect(settings.toJson()['autoPdfSearchEnabled'], true);
    expect(settings.toJson()['selectionHandleShape'], 'triangular');
    expect(settings.toJson()['viewerAdvancedSelection'], true);
    expect(settings.toJson()['viewerDrawingBarSide'], 'right');
    expect(settings.toJson()['viewerHighlightColor'], 'blue');
    expect(settings.toJson()['viewerMouseScrollAmount'], 0.8);
    expect(settings.toJson()['viewerContextMenuPosition'], 'followsPdf');
    expect(settings.toJson()['debugEnabled'], true);
    expect(settings.toJson()['debugRefreshIntervalMs'], 2000);
    expect(settings.toJson()['debugShowStorage'], false);
  });

  test('JSON inválido ou ausente cai nos padrões', () {
    final settings = AppSettings.fromJson({
      'themeMode': 'inexistente',
      'accentColor': 42,
      'pdfCardCornerRadius': 99,
      'discoveryDirectories': 'não é lista',
      'autoPdfSearchEnabled': 'sim',
      'selectionHandleShape': 'hexagonal',
      'viewerAdvancedSelection': 'sim',
      'viewerDrawingBarSide': 'centro',
      'viewerStartWithSelection': 'sim',
      'viewerOpenAnnotationsOnStart': null,
      'viewerHighlightColor': 'rosa-choque',
      'viewerMouseScrollAmount': 5,
      'viewerContextMenuPosition': 'preso',
      'debugEnabled': 'talvez',
      'debugRefreshIntervalMs': 1234,
      'debugShowFps': 1,
      'debugShowPageLoad': null,
      'debugShowMemory': 'não',
      'debugShowStorage': 0,
    });

    expect(settings, const AppSettings());
  });

  test('busca automática começa desativada em configurações antigas', () {
    expect(AppSettings.fromJson({}).autoPdfSearchEnabled, isFalse);
    expect(
      AppSettings.fromJson({'autoPdfSearchEnabled': 1}).autoPdfSearchEnabled,
      isFalse,
    );
    expect(
      const AppSettings()
          .copyWith(autoPdfSearchEnabled: true)
          .autoPdfSearchEnabled,
      isTrue,
    );
  });

  test('lê a chave legada mobileSelectionHandleShape', () {
    final settings = AppSettings.fromJson({
      'mobileSelectionHandleShape': 'square',
    });

    expect(settings.selectionHandleShape, SelectionHandleShape.square);
    expect(settings.viewerAdvancedSelection, isFalse);
  });

  test('valida e deduplica diretórios de descoberta no JSON', () {
    final parsed = AppSettings.fromJson({
      'discoveryDirectories': [
        {'path': ' /documentos/estudos ', 'recursive': true},
        {'path': '/documentos/../documentos/estudos', 'recursive': false},
        {'path': '   '},
        {'path': 42},
        'inválido',
        {'path': '/downloads'},
      ],
    });

    expect(parsed.discoveryDirectories, const [
      DiscoveryDirectory(path: '/documentos/estudos', recursive: true),
      DiscoveryDirectory(path: '/downloads', recursive: false),
    ]);
  });

  test('arredondamento dos cartões aceita apenas a faixa válida', () {
    for (final valid in [0, 12, 24]) {
      expect(
        AppSettings.fromJson({'pdfCardCornerRadius': valid})
            .pdfCardCornerRadius,
        valid.toDouble(),
      );
    }
    for (final invalid in [-1, 25, double.nan, '12', null]) {
      expect(
        AppSettings.fromJson({'pdfCardCornerRadius': invalid})
            .pdfCardCornerRadius,
        AppSettings.defaultPdfCardCornerRadius,
      );
    }
  });

  test('quantidade de rolagem do mouse aceita apenas a faixa válida', () {
    final settings = const AppSettings().copyWith(viewerMouseScrollAmount: 0.6);
    expect(settings.viewerMouseScrollAmount, 0.6);

    for (final invalid in [0.0, 0.05, 1.5, -1.0, '0.5', null]) {
      final parsed = AppSettings.fromJson({'viewerMouseScrollAmount': invalid});
      expect(parsed.viewerMouseScrollAmount, 0.4);
    }
  });

  test('desfoque local por componente usa padrão e aceita valores válidos', () {
    const settings = AppSettings(
      componentBlur: {
        TransparentComponent.floatingToolbar: 8.0,
        TransparentComponent.selectionMenu: 12.0,
      },
    );

    expect(settings.blurOf(TransparentComponent.floatingToolbar), 8.0);
    expect(settings.blurOf(TransparentComponent.selectionMenu), 12.0);
    expect(settings.blurOf(TransparentComponent.performancePanel), 0.0);

    final copied = settings.copyWith(
      componentBlur: {TransparentComponent.annotationsPanel: 6.0},
    );
    expect(copied.blurOf(TransparentComponent.annotationsPanel), 6.0);
    expect(copied.blurOf(TransparentComponent.floatingToolbar), 16.0);

    expect(
      const AppSettings(
        componentBlur: {TransparentComponent.floatingToolbar: 16.0},
      ),
      const AppSettings(),
    );
  });

  test('desfoque global vale para todos os componentes', () {
    const settings = AppSettings(
      blurUseGlobal: true,
      globalBlur: 10.0,
      componentBlur: {TransparentComponent.floatingToolbar: 4.0},
    );

    for (final component in TransparentComponent.values) {
      expect(settings.blurOf(component), 10.0);
    }
    expect(settings.localBlur(TransparentComponent.floatingToolbar), 4.0);

    final local = settings.copyWith(blurUseGlobal: false);
    expect(local.blurOf(TransparentComponent.floatingToolbar), 4.0);
    expect(local.blurOf(TransparentComponent.performancePanel), 0.0);
  });

  test('JSON preserva e valida o desfoque global', () {
    const settings = AppSettings(
      blurUseGlobal: true,
      globalBlur: 12.0,
      componentBlur: {
        TransparentComponent.floatingToolbar: 8.0,
        TransparentComponent.selectionMenu: 12.0,
      },
    );

    expect(AppSettings.fromJson(settings.toJson()), settings);
    expect(settings.toJson()['blurUseGlobal'], true);
    expect(settings.toJson()['globalBlur'], 12.0);

    final invalid = AppSettings.fromJson({
      'blurUseGlobal': 'sim',
      'globalBlur': 40,
    });
    expect(invalid.blurUseGlobal, isFalse);
    expect(invalid.globalBlur, 16.0);

    final negative = AppSettings.fromJson({'globalBlur': -1});
    expect(negative.globalBlur, 16.0);

    final valid = AppSettings.fromJson({
      'blurUseGlobal': true,
      'globalBlur': 0,
    });
    expect(valid.blurUseGlobal, isTrue);
    expect(valid.blurOf(TransparentComponent.annotationsPanel), 0.0);
  });

  test('JSON preserva e valida o desfoque por componente', () {
    const settings = AppSettings(
      componentBlur: {
        TransparentComponent.floatingToolbar: 8.0,
        TransparentComponent.selectionMenu: 12.0,
      },
    );

    expect(AppSettings.fromJson(settings.toJson()), settings);
    expect(settings.toJson()['componentBlur'], {
      'floatingToolbar': 8.0,
      'selectionMenu': 12.0,
    });

    final parsed = AppSettings.fromJson({
      'componentBlur': {
        'floatingToolbar': 40,
        'performancePanel': -1,
        'selectionMenu': 'forte',
        'desconhecido': 4,
        'annotationsPanel': 6,
      },
    });
    expect(parsed.blurOf(TransparentComponent.floatingToolbar), 16.0);
    expect(parsed.blurOf(TransparentComponent.performancePanel), 0.0);
    expect(parsed.blurOf(TransparentComponent.selectionMenu), 0.0);
    expect(parsed.blurOf(TransparentComponent.annotationsPanel), 6.0);
  });

  test('copyWith altera preferências de depuração', () {
    const settings = AppSettings();
    final updated = settings.copyWith(
      debugEnabled: true,
      debugRefreshIntervalMs: 500,
      debugShowFps: false,
      debugShowStorage: false,
    );

    expect(updated.debugEnabled, isTrue);
    expect(updated.debugRefreshIntervalMs, 500);
    expect(updated.debugShowFps, isFalse);
    expect(updated.debugShowPageLoad, isTrue);
    expect(updated.debugShowMemory, isTrue);
    expect(updated.debugShowStorage, isFalse);
  });

  test('rótulos exibidos na interface', () {
    expect(AppThemeMode.system.label, 'Sistema');
    expect(AppThemeMode.dark.label, 'Escuro');
    expect(AppAccentColor.green.label, 'Verde');
    expect(AppAccentColor.red.label, 'Vermelho');
    expect(AppAccentColor.gray.label, 'Cinza');
    expect(AppAccentColor.cyan.label, 'Ciano');
    expect(ViewerHighlightColor.pink.label, 'Rosa');
    expect(ViewerHighlightColor.red.label, 'Vermelho');
    expect(ViewerHighlightColor.gray.label, 'Cinza');
    expect(ViewerHighlightColor.cyan.label, 'Ciano');
    expect(ViewerContextMenuPosition.followsPdf.label, 'Segue o PDF');
    expect(ViewerContextMenuPosition.fixedOnScreen.label, 'Fixo na tela');
    expect(ViewerDrawingBarSide.left.label, 'Esquerda');
    expect(ViewerDrawingBarSide.right.label, 'Direita');
  });

  test('novas cores persistem no JSON e cobrem a paleta de marcações', () {
    const settings = AppSettings(
      accentColor: AppAccentColor.red,
      viewerHighlightColor: ViewerHighlightColor.cyan,
    );
    final json = settings.toJson();
    expect(json['accentColor'], 'red');
    expect(json['viewerHighlightColor'], 'cyan');
    expect(AppSettings.fromJson(json), settings);
    expect(AppAccentColor.fromJson('gray'), AppAccentColor.gray);
    expect(ViewerHighlightColor.fromJson('gray'), ViewerHighlightColor.gray);

    final markingNames = MarkingColor.values.map((color) => color.name).toSet();
    for (final color in ViewerHighlightColor.values) {
      expect(markingNames, contains(color.name));
    }
  });
}
