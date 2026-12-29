import '../../../core/files/file_path_identity.dart';
import '../../discovery/domain/discovery_directory.dart';
import 'settings_options.dart';

export '../../discovery/domain/discovery_directory.dart';
export 'settings_options.dart';

/// Preferências persistidas do Detium.
class AppSettings {
  const AppSettings({
    this.themeMode = AppThemeMode.light,
    this.accentColor = AppAccentColor.blue,
    this.pdfCardCornerRadius = defaultPdfCardCornerRadius,
    this.discoveryDirectories = const [],
    this.autoPdfSearchEnabled = false,
    this.selectionHandleShape = SelectionHandleShape.circular,
    this.viewerAdvancedSelection = false,
    this.viewerDrawingBarSide = ViewerDrawingBarSide.left,
    this.viewerStartWithSelection = false,
    this.viewerOpenAnnotationsOnStart = false,
    this.viewerHighlightColor = ViewerHighlightColor.yellow,
    this.viewerChooseColorBeforeMarking = false,
    this.viewerMouseScrollAmount = defaultViewerMouseScrollAmount,
    this.viewerContextMenuPosition = ViewerContextMenuPosition.fixedOnScreen,
    this.transparencyUseGlobal = true,
    this.globalTransparency = defaultGlobalTransparency,
    this.componentTransparency = const {},
    this.blurUseGlobal = false,
    this.globalBlur = defaultGlobalBlur,
    this.componentBlur = const {},
    this.debugEnabled = false,
    this.debugRefreshIntervalMs = defaultDebugRefreshIntervalMs,
    this.debugShowFps = true,
    this.debugShowPageLoad = true,
    this.debugShowMemory = true,
    this.debugShowStorage = true,
  });

  /// Quantidade padrão de rolagem por evento da roda do mouse (40% na
  /// interface; escala de 3x no viewer).
  static const double defaultViewerMouseScrollAmount = 0.4;

  /// Limites aceitos para a quantidade de rolagem do mouse.
  static const double minViewerMouseScrollAmount = 0.1;
  static const double maxViewerMouseScrollAmount = 1.0;

  /// Transparência global padrão (20%).
  static const double defaultGlobalTransparency = 0.2;

  /// Limites e passo aceitos para a transparência (0% a 90%, passo de 5%).
  static const double minTransparency = 0.0;
  static const double maxTransparency = 0.9;
  static const double transparencyStep = 0.05;

  /// Desfoque global padrão (16 px, mesmo efeito de vidro fosco da barra).
  static const double defaultGlobalBlur = 16.0;

  /// Limites e passo aceitos para o desfoque de fundo (0 a 32 px, passo de 1).
  static const double minBlur = 0.0;
  static const double maxBlur = 32.0;
  static const double blurStep = 1.0;

  /// Intervalo padrão de atualização do painel de desempenho.
  static const int defaultDebugRefreshIntervalMs = 1000;

  /// Intervalos oferecidos na tela de configurações.
  static const List<int> debugRefreshIntervalOptions = [500, 1000, 2000, 5000];

  /// Raio padrão dos cantos dos cartões quadrados de PDF na Home.
  static const double defaultPdfCardCornerRadius = 12.0;

  /// Limites aceitos para o arredondamento dos cartões de PDF.
  static const double minPdfCardCornerRadius = 0.0;
  static const double maxPdfCardCornerRadius = 24.0;

  /// Tema claro/escuro/sistema.
  final AppThemeMode themeMode;

  /// Cor usada como semente do `ColorScheme` do app.
  final AppAccentColor accentColor;

  /// Arredondamento (em pixels) dos cartões quadrados de PDF na Home.
  final double pdfCardCornerRadius;

  /// Diretórios usados na descoberta de PDFs, em ordem de prioridade.
  final List<DiscoveryDirectory> discoveryDirectories;

  /// Pesquisa PDFs automaticamente ao abrir o app (desativada por padrão).
  final bool autoPdfSearchEnabled;

  /// Formato das alças de seleção de texto da seleção avançada.
  final SelectionHandleShape selectionHandleShape;

  /// Ativa no desktop o comportamento de seleção avançada usado no mobile.
  ///
  /// No mobile a seleção avançada é sempre obrigatória; esta preferência é
  /// considerada apenas no desktop.
  final bool viewerAdvancedSelection;

  /// Lado da tela onde a barra vertical de pintura fica no mobile.
  final ViewerDrawingBarSide viewerDrawingBarSide;

  /// Abre novos documentos com a ferramenta de seleção de texto ativa.
  final bool viewerStartWithSelection;

  /// Abre o painel lateral de anotações junto com o documento.
  final bool viewerOpenAnnotationsOnStart;

  /// Cor padrão das marcações livres.
  final ViewerHighlightColor viewerHighlightColor;

  /// Apresenta a escolha de cor antes de concluir marcações convencionais.
  final bool viewerChooseColorBeforeMarking;

  /// Fator aplicado ao delta da roda do mouse no visualizador.
  final double viewerMouseScrollAmount;

  /// Se o menu de contexto segue o documento ou fica fixo na tela.
  final ViewerContextMenuPosition viewerContextMenuPosition;

  /// Quando verdadeiro, [globalTransparency] vale para todos os componentes;
  /// quando falso, cada componente usa a sua transparência local.
  final bool transparencyUseGlobal;

  /// Transparência única aplicada a todos os componentes (0.0 a 0.9).
  final double globalTransparency;

  /// Transparência local escolhida por componente. Os ausentes usam
  /// [TransparentComponent.defaultTransparency].
  final Map<TransparentComponent, double> componentTransparency;

  /// Quando verdadeiro, [globalBlur] vale para todos os componentes;
  /// quando falso, cada componente usa o seu desfoque local.
  final bool blurUseGlobal;

  /// Desfoque único aplicado a todos os componentes (0 a 32 px).
  final double globalBlur;

  /// Desfoque local escolhido por componente, em pixels. Os ausentes usam
  /// [TransparentComponent.defaultBlur].
  final Map<TransparentComponent, double> componentBlur;

  /// Transparência local do componente, ignorando o modo global.
  double localTransparency(TransparentComponent component) {
    return componentTransparency[component] ?? component.defaultTransparency;
  }

  /// Desfoque local do componente, em pixels.
  double localBlur(TransparentComponent component) {
    return componentBlur[component] ?? component.defaultBlur;
  }

  /// Desfoque efetivo do componente (global ou local, conforme o modo).
  double blurOf(TransparentComponent component) {
    return blurUseGlobal ? globalBlur : localBlur(component);
  }

  /// Transparência efetiva do componente (global ou local, conforme o modo).
  double transparencyOf(TransparentComponent component) {
    return transparencyUseGlobal
        ? globalTransparency
        : localTransparency(component);
  }

  /// Opacidade efetiva do fundo do componente (1 - transparência).
  double opacityOf(TransparentComponent component) {
    return 1.0 - transparencyOf(component);
  }

  /// Ativa o painel de desempenho no visualizador.
  final bool debugEnabled;

  /// Intervalo entre atualizações do painel de desempenho, em milissegundos.
  final int debugRefreshIntervalMs;

  /// Métricas exibidas no painel de desempenho.
  final bool debugShowFps;
  final bool debugShowPageLoad;
  final bool debugShowMemory;
  final bool debugShowStorage;

  AppSettings copyWith({
    AppThemeMode? themeMode,
    AppAccentColor? accentColor,
    double? pdfCardCornerRadius,
    List<DiscoveryDirectory>? discoveryDirectories,
    bool? autoPdfSearchEnabled,
    SelectionHandleShape? selectionHandleShape,
    bool? viewerAdvancedSelection,
    ViewerDrawingBarSide? viewerDrawingBarSide,
    bool? viewerStartWithSelection,
    bool? viewerOpenAnnotationsOnStart,
    ViewerHighlightColor? viewerHighlightColor,
    bool? viewerChooseColorBeforeMarking,
    double? viewerMouseScrollAmount,
    ViewerContextMenuPosition? viewerContextMenuPosition,
    bool? transparencyUseGlobal,
    double? globalTransparency,
    Map<TransparentComponent, double>? componentTransparency,
    bool? blurUseGlobal,
    double? globalBlur,
    Map<TransparentComponent, double>? componentBlur,
    bool? debugEnabled,
    int? debugRefreshIntervalMs,
    bool? debugShowFps,
    bool? debugShowPageLoad,
    bool? debugShowMemory,
    bool? debugShowStorage,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      accentColor: accentColor ?? this.accentColor,
      pdfCardCornerRadius: pdfCardCornerRadius ?? this.pdfCardCornerRadius,
      discoveryDirectories: discoveryDirectories ?? this.discoveryDirectories,
      autoPdfSearchEnabled: autoPdfSearchEnabled ?? this.autoPdfSearchEnabled,
      selectionHandleShape: selectionHandleShape ?? this.selectionHandleShape,
      viewerAdvancedSelection:
          viewerAdvancedSelection ?? this.viewerAdvancedSelection,
      viewerDrawingBarSide: viewerDrawingBarSide ?? this.viewerDrawingBarSide,
      viewerStartWithSelection:
          viewerStartWithSelection ?? this.viewerStartWithSelection,
      viewerOpenAnnotationsOnStart:
          viewerOpenAnnotationsOnStart ?? this.viewerOpenAnnotationsOnStart,
      viewerHighlightColor: viewerHighlightColor ?? this.viewerHighlightColor,
      viewerChooseColorBeforeMarking:
          viewerChooseColorBeforeMarking ?? this.viewerChooseColorBeforeMarking,
      viewerMouseScrollAmount:
          viewerMouseScrollAmount ?? this.viewerMouseScrollAmount,
      viewerContextMenuPosition:
          viewerContextMenuPosition ?? this.viewerContextMenuPosition,
      transparencyUseGlobal:
          transparencyUseGlobal ?? this.transparencyUseGlobal,
      globalTransparency: globalTransparency ?? this.globalTransparency,
      componentTransparency:
          componentTransparency ?? this.componentTransparency,
      blurUseGlobal: blurUseGlobal ?? this.blurUseGlobal,
      globalBlur: globalBlur ?? this.globalBlur,
      componentBlur: componentBlur ?? this.componentBlur,
      debugEnabled: debugEnabled ?? this.debugEnabled,
      debugRefreshIntervalMs:
          debugRefreshIntervalMs ?? this.debugRefreshIntervalMs,
      debugShowFps: debugShowFps ?? this.debugShowFps,
      debugShowPageLoad: debugShowPageLoad ?? this.debugShowPageLoad,
      debugShowMemory: debugShowMemory ?? this.debugShowMemory,
      debugShowStorage: debugShowStorage ?? this.debugShowStorage,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'themeMode': themeMode.name,
      'accentColor': accentColor.name,
      'pdfCardCornerRadius': pdfCardCornerRadius,
      'discoveryDirectories': [
        for (final directory in discoveryDirectories) directory.toJson(),
      ],
      'autoPdfSearchEnabled': autoPdfSearchEnabled,
      'selectionHandleShape': selectionHandleShape.name,
      'viewerAdvancedSelection': viewerAdvancedSelection,
      'viewerDrawingBarSide': viewerDrawingBarSide.name,
      'viewerStartWithSelection': viewerStartWithSelection,
      'viewerOpenAnnotationsOnStart': viewerOpenAnnotationsOnStart,
      'viewerHighlightColor': viewerHighlightColor.name,
      'viewerChooseColorBeforeMarking': viewerChooseColorBeforeMarking,
      'viewerMouseScrollAmount': viewerMouseScrollAmount,
      'viewerContextMenuPosition': viewerContextMenuPosition.name,
      'transparencyUseGlobal': transparencyUseGlobal,
      'globalTransparency': globalTransparency,
      'componentTransparency': {
        for (final entry in componentTransparency.entries)
          entry.key.name: entry.value,
      },
      'blurUseGlobal': blurUseGlobal,
      'globalBlur': globalBlur,
      'componentBlur': {
        for (final entry in componentBlur.entries) entry.key.name: entry.value,
      },
      'debugEnabled': debugEnabled,
      'debugRefreshIntervalMs': debugRefreshIntervalMs,
      'debugShowFps': debugShowFps,
      'debugShowPageLoad': debugShowPageLoad,
      'debugShowMemory': debugShowMemory,
      'debugShowStorage': debugShowStorage,
    };
  }

  /// Reconstrói as preferências com tolerância a campos ausentes/inválidos.
  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final startWithSelection = json['viewerStartWithSelection'];
    final advancedSelection = json['viewerAdvancedSelection'];
    final openAnnotations = json['viewerOpenAnnotationsOnStart'];
    final chooseColorBeforeMarking = json['viewerChooseColorBeforeMarking'];
    final useGlobal = json['transparencyUseGlobal'];
    final blurUseGlobal = json['blurUseGlobal'];
    final debugEnabled = json['debugEnabled'];
    final debugInterval = json['debugRefreshIntervalMs'];
    final debugShowFps = json['debugShowFps'];
    final debugShowPageLoad = json['debugShowPageLoad'];
    final debugShowMemory = json['debugShowMemory'];
    final debugShowStorage = json['debugShowStorage'];
    return AppSettings(
      themeMode: AppThemeMode.fromJson(json['themeMode']),
      accentColor: AppAccentColor.fromJson(json['accentColor']),
      pdfCardCornerRadius: _parseCardCornerRadius(json['pdfCardCornerRadius']),
      discoveryDirectories: _parseDiscoveryDirectories(
        json['discoveryDirectories'],
      ),
      autoPdfSearchEnabled: json['autoPdfSearchEnabled'] == true,
      selectionHandleShape: SelectionHandleShape.fromJson(
        json['selectionHandleShape'] ?? json['mobileSelectionHandleShape'],
      ),
      viewerDrawingBarSide: ViewerDrawingBarSide.fromJson(
        json['viewerDrawingBarSide'],
      ),
      viewerStartWithSelection: startWithSelection is bool
          ? startWithSelection
          : false,
      viewerAdvancedSelection: advancedSelection is bool
          ? advancedSelection
          : false,
      viewerOpenAnnotationsOnStart: openAnnotations is bool
          ? openAnnotations
          : false,
      viewerHighlightColor: ViewerHighlightColor.fromJson(
        json['viewerHighlightColor'],
      ),
      viewerChooseColorBeforeMarking: chooseColorBeforeMarking is bool
          ? chooseColorBeforeMarking
          : false,
      viewerMouseScrollAmount: _parseMouseScrollAmount(
        json['viewerMouseScrollAmount'],
      ),
      viewerContextMenuPosition: ViewerContextMenuPosition.fromJson(
        json['viewerContextMenuPosition'],
      ),
      transparencyUseGlobal: useGlobal is bool ? useGlobal : true,
      globalTransparency:
          _parseTransparency(json['globalTransparency']) ??
          defaultGlobalTransparency,
      componentTransparency: _parseComponentTransparency(
        json['componentTransparency'],
      ),
      blurUseGlobal: blurUseGlobal is bool ? blurUseGlobal : false,
      globalBlur: _parseBlur(json['globalBlur']) ?? defaultGlobalBlur,
      componentBlur: _parseComponentBlur(json['componentBlur']),
      debugEnabled: debugEnabled is bool ? debugEnabled : false,
      debugRefreshIntervalMs:
          debugInterval is int &&
              debugRefreshIntervalOptions.contains(debugInterval)
          ? debugInterval
          : defaultDebugRefreshIntervalMs,
      debugShowFps: debugShowFps is bool ? debugShowFps : true,
      debugShowPageLoad: debugShowPageLoad is bool ? debugShowPageLoad : true,
      debugShowMemory: debugShowMemory is bool ? debugShowMemory : true,
      debugShowStorage: debugShowStorage is bool ? debugShowStorage : true,
    );
  }

  static double _parseCardCornerRadius(Object? value) {
    if (value is! num) return defaultPdfCardCornerRadius;
    final radius = value.toDouble();
    if (!radius.isFinite ||
        radius < minPdfCardCornerRadius ||
        radius > maxPdfCardCornerRadius) {
      return defaultPdfCardCornerRadius;
    }
    return radius;
  }

  static List<DiscoveryDirectory> _parseDiscoveryDirectories(Object? value) {
    if (value is! List) return const [];
    final result = <DiscoveryDirectory>[];
    final seen = <String>{};
    for (final entry in value) {
      if (entry is! Map) continue;
      final rawPath = entry['path'];
      if (rawPath is! String) continue;
      final path = rawPath.trim();
      if (path.isEmpty) continue;
      final key = normalizeFilePath(path);
      if (!seen.add(key)) continue;
      result.add(
        DiscoveryDirectory(
          path: path,
          recursive: entry['recursive'] is bool
              ? entry['recursive']! as bool
              : false,
        ),
      );
    }
    return List.unmodifiable(result);
  }

  static double? _parseTransparency(Object? value) {
    if (value is! num) return null;
    final amount = value.toDouble();
    if (!amount.isFinite ||
        amount < minTransparency ||
        amount > maxTransparency) {
      return null;
    }
    return amount;
  }

  static Map<TransparentComponent, double> _parseComponentTransparency(
    Object? value,
  ) {
    if (value is! Map) return const {};
    final result = <TransparentComponent, double>{};
    for (final entry in value.entries) {
      final component = TransparentComponent.fromName(entry.key);
      final amount = _parseTransparency(entry.value);
      if (component != null && amount != null) result[component] = amount;
    }
    return result;
  }

  static double? _parseBlur(Object? value) {
    if (value is! num) return null;
    final amount = value.toDouble();
    if (!amount.isFinite || amount < minBlur || amount > maxBlur) {
      return null;
    }
    return amount;
  }

  static Map<TransparentComponent, double> _parseComponentBlur(Object? value) {
    if (value is! Map) return const {};
    final result = <TransparentComponent, double>{};
    for (final entry in value.entries) {
      final component = TransparentComponent.fromName(entry.key);
      final amount = _parseBlur(entry.value);
      if (component != null && amount != null) result[component] = amount;
    }
    return result;
  }

  static double _parseMouseScrollAmount(Object? value) {
    if (value is! num) return defaultViewerMouseScrollAmount;
    final amount = value.toDouble();
    if (amount < minViewerMouseScrollAmount ||
        amount > maxViewerMouseScrollAmount) {
      return defaultViewerMouseScrollAmount;
    }
    return amount;
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AppSettings &&
            other.themeMode == themeMode &&
            other.accentColor == accentColor &&
            other.pdfCardCornerRadius == pdfCardCornerRadius &&
            _sameDirectories(
              other.discoveryDirectories,
              discoveryDirectories,
            ) &&
            other.autoPdfSearchEnabled == autoPdfSearchEnabled &&
            other.selectionHandleShape == selectionHandleShape &&
            other.viewerAdvancedSelection == viewerAdvancedSelection &&
            other.viewerDrawingBarSide == viewerDrawingBarSide &&
            other.viewerStartWithSelection == viewerStartWithSelection &&
            other.viewerOpenAnnotationsOnStart ==
                viewerOpenAnnotationsOnStart &&
            other.viewerHighlightColor == viewerHighlightColor &&
            other.viewerChooseColorBeforeMarking ==
                viewerChooseColorBeforeMarking &&
            other.viewerMouseScrollAmount == viewerMouseScrollAmount &&
            other.viewerContextMenuPosition == viewerContextMenuPosition &&
            other.transparencyUseGlobal == transparencyUseGlobal &&
            other.globalTransparency == globalTransparency &&
            other.blurUseGlobal == blurUseGlobal &&
            other.globalBlur == globalBlur &&
            TransparentComponent.values.every(
              (c) => other.localTransparency(c) == localTransparency(c),
            ) &&
            TransparentComponent.values.every(
              (c) => other.localBlur(c) == localBlur(c),
            ) &&
            other.debugEnabled == debugEnabled &&
            other.debugRefreshIntervalMs == debugRefreshIntervalMs &&
            other.debugShowFps == debugShowFps &&
            other.debugShowPageLoad == debugShowPageLoad &&
            other.debugShowMemory == debugShowMemory &&
            other.debugShowStorage == debugShowStorage;
  }

  @override
  int get hashCode => Object.hashAll([
    themeMode,
    accentColor,
    pdfCardCornerRadius,
    Object.hashAll(discoveryDirectories),
    autoPdfSearchEnabled,
    selectionHandleShape,
    viewerAdvancedSelection,
    viewerDrawingBarSide,
    viewerStartWithSelection,
    viewerOpenAnnotationsOnStart,
    viewerHighlightColor,
    viewerChooseColorBeforeMarking,
    viewerMouseScrollAmount,
    viewerContextMenuPosition,
    transparencyUseGlobal,
    globalTransparency,
    Object.hashAll([
      for (final c in TransparentComponent.values) localTransparency(c),
    ]),
    blurUseGlobal,
    globalBlur,
    Object.hashAll([for (final c in TransparentComponent.values) localBlur(c)]),
    debugEnabled,
    debugRefreshIntervalMs,
    debugShowFps,
    debugShowPageLoad,
    debugShowMemory,
    debugShowStorage,
  ]);

  static bool _sameDirectories(
    List<DiscoveryDirectory> a,
    List<DiscoveryDirectory> b,
  ) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
