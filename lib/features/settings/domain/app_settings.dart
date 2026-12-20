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
    debugEnabled,
    debugRefreshIntervalMs,
    debugShowFps,
    debugShowPageLoad,
    debugShowMemory,
    debugShowStorage,
  );
}
