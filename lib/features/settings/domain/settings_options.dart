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
  teal(0xFF00796B, 'Verde-água'),
  red(0xFFD32F2F, 'Vermelho'),
  gray(0xFF616161, 'Cinza'),
  cyan(0xFF0097A7, 'Ciano');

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
  pink(0xFFF48FB1, 'Rosa'),
  red(0xFFEF9A9A, 'Vermelho'),
  gray(0xFFBDBDBD, 'Cinza'),
  cyan(0xFF4DD0E1, 'Ciano');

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

/// Lado da tela onde a barra vertical de pintura fica no celular.
enum ViewerDrawingBarSide {
  left('Esquerda'),
  right('Direita');

  const ViewerDrawingBarSide(this.label);

  /// Nome exibido na tela de configurações.
  final String label;

  /// Reconstrói o lado salvo no JSON; valores desconhecidos caem em [left].
  static ViewerDrawingBarSide fromJson(Object? value) {
    for (final side in values) {
      if (side.name == value) return side;
    }
    return ViewerDrawingBarSide.left;
  }
}

/// Formato das alças/indicadores de seleção de texto no visualizador.
///
/// Aplicado na seleção avançada (sempre ativa no mobile e opcional no desktop).
enum SelectionHandleShape {
  circular('Circular'),
  triangular('Triangular'),
  square('Quadrada');

  const SelectionHandleShape(this.label);

  /// Nome exibido na tela de configurações.
  final String label;

  /// Reconstrói a opção salva no JSON; desconhecidos caem em [circular].
  static SelectionHandleShape fromJson(Object? value) {
    for (final shape in values) {
      if (shape.name == value) return shape;
    }
    return SelectionHandleShape.circular;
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
