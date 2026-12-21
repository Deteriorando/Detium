/// Modo de tema escolhido nas configurações do app.
enum AppThemeMode {
  system,
  light,
  dark;

  /// Rótulo exibido na tela de configurações.
  String get label => switch (this) {
    AppThemeMode.system => 'Sistema',
    AppThemeMode.light => 'Claro',
    AppThemeMode.dark => 'Escuro',
  };

  /// Reconstrói o modo salvo no JSON; valores desconhecidos caem em [light].
  static AppThemeMode fromJson(Object? value) {
    for (final mode in values) {
      if (mode.name == value) return mode;
    }
    return AppThemeMode.light;
  }
}

/// Cor de destaque usada para gerar o tema Material do app.
///
/// A interface mostra o nome e a amostra; o domínio guarda apenas o ARGB para
/// não depender de widgets.
enum AppAccentColor {
  blue(0xFF1E88E5, 'Azul'),
  green(0xFF2E7D32, 'Verde'),
  purple(0xFF6A1B9A, 'Roxo'),
  orange(0xFFEF6C00, 'Laranja'),
  teal(0xFF00796B, 'Verde-água');

  const AppAccentColor(this.argb, this.label);

  /// Valor ARGB da cor de destaque.
  final int argb;

  /// Nome exibido na tela de configurações.
  final String label;

  /// Reconstrói a cor salva no JSON; valores desconhecidos caem em [blue].
  static AppAccentColor fromJson(Object? value) {
    for (final color in values) {
      if (color.name == value) return color;
    }
    return AppAccentColor.blue;
  }
}

/// Cor padrão das marcações livres criadas no visualizador.
///
/// Os nomes coincidem com `MarkingColor` para que o app converta sem depender
/// do domínio de marcações nas configurações.
enum ViewerHighlightColor {
  yellow(0xFFFFEB3B, 'Amarelo'),
  green(0xFF81C784, 'Verde'),
  blue(0xFF64B5F6, 'Azul'),
  pink(0xFFF48FB1, 'Rosa');

  const ViewerHighlightColor(this.argb, this.label);

  /// Valor ARGB usado na pintura da marcação.
  final int argb;

  /// Nome exibido na tela de configurações.
  final String label;

  /// Reconstrói a cor salva no JSON; valores desconhecidos caem em [yellow].
  static ViewerHighlightColor fromJson(Object? value) {
    for (final color in values) {
      if (color.name == value) return color;
    }
    return ViewerHighlightColor.yellow;
  }
}

/// Comportamento do menu de contexto da seleção ao mover ou rolar o PDF.
enum ViewerContextMenuPosition {
  followsPdf('Segue o PDF'),
  fixedOnScreen('Fixo na tela');

  const ViewerContextMenuPosition(this.label);

  /// Nome exibido na tela de configurações.
  final String label;

  /// Reconstrói a opção salva no JSON; valores desconhecidos caem em
  /// [fixedOnScreen].
  static ViewerContextMenuPosition fromJson(Object? value) {
    for (final position in values) {
      if (position.name == value) return position;
    }
    return ViewerContextMenuPosition.fixedOnScreen;
  }
}

/// Componentes flutuantes cuja transparência e desfoque de fundo são ajustáveis.
enum TransparentComponent {
  floatingToolbar('Barra de ferramentas', 0.45, 16.0),
  performancePanel('Painel de desempenho', 0.05, 0.0),
  selectionMenu('Menu de seleção', 0.0, 0.0),
  annotationsPanel('Painel de anotações', 0.0, 0.0);

  const TransparentComponent(
    this.label,
    this.defaultTransparency,
    this.defaultBlur,
  );

  /// Nome exibido na tela de configurações.
  final String label;

  /// Transparência local padrão (aparência original do componente).
  final double defaultTransparency;

  /// Desfoque de fundo local padrão, em pixels.
  final double defaultBlur;

  /// Reconstrói o componente a partir do nome salvo; desconhecidos viram nulo.
  static TransparentComponent? fromName(Object? value) {
    for (final component in values) {
      if (component.name == value) return component;
    }
    return null;
  }
}

/// Preferências persistidas do Detium.
class AppSettings {
  const AppSettings({
    this.themeMode = AppThemeMode.light,
    this.accentColor = AppAccentColor.blue,
    this.viewerStartWithSelection = false,
    this.viewerOpenAnnotationsOnStart = false,
    this.viewerHighlightColor = ViewerHighlightColor.yellow,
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

  /// Tema claro/escuro/sistema.
  final AppThemeMode themeMode;

  /// Cor usada como semente do `ColorScheme` do app.
  final AppAccentColor accentColor;

  /// Abre novos documentos com a ferramenta de seleção de texto ativa.
  final bool viewerStartWithSelection;

  /// Abre o painel lateral de anotações junto com o documento.
  final bool viewerOpenAnnotationsOnStart;

  /// Cor padrão das marcações livres.
  final ViewerHighlightColor viewerHighlightColor;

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
    bool? viewerStartWithSelection,
    bool? viewerOpenAnnotationsOnStart,
    ViewerHighlightColor? viewerHighlightColor,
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
      viewerStartWithSelection:
          viewerStartWithSelection ?? this.viewerStartWithSelection,
      viewerOpenAnnotationsOnStart:
          viewerOpenAnnotationsOnStart ?? this.viewerOpenAnnotationsOnStart,
      viewerHighlightColor: viewerHighlightColor ?? this.viewerHighlightColor,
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
      'viewerStartWithSelection': viewerStartWithSelection,
      'viewerOpenAnnotationsOnStart': viewerOpenAnnotationsOnStart,
      'viewerHighlightColor': viewerHighlightColor.name,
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
    final openAnnotations = json['viewerOpenAnnotationsOnStart'];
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
      viewerStartWithSelection: startWithSelection is bool
          ? startWithSelection
          : false,
      viewerOpenAnnotationsOnStart: openAnnotations is bool
          ? openAnnotations
          : false,
      viewerHighlightColor: ViewerHighlightColor.fromJson(
        json['viewerHighlightColor'],
      ),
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
            other.viewerStartWithSelection == viewerStartWithSelection &&
            other.viewerOpenAnnotationsOnStart ==
                viewerOpenAnnotationsOnStart &&
            other.viewerHighlightColor == viewerHighlightColor &&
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
  int get hashCode => Object.hash(
    themeMode,
    accentColor,
    viewerStartWithSelection,
    viewerOpenAnnotationsOnStart,
    viewerHighlightColor,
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
  );
}
