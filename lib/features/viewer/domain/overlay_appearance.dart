/// Aparência (opacidade e desfoque) do fundo de cada camada flutuante do
/// visualizador.
///
/// O app calcula os valores a partir das preferências de transparência e
/// desfoque e os injeta no leitor, que não conhece as configurações.
class ViewerOverlayAppearance {
  const ViewerOverlayAppearance({
    this.toolbarOpacity = defaultToolbarOpacity,
    this.toolbarBlur = defaultToolbarBlur,
    this.performancePanelOpacity = defaultPerformancePanelOpacity,
    this.performancePanelBlur = defaultPerformancePanelBlur,
    this.selectionMenuOpacity = defaultSelectionMenuOpacity,
    this.selectionMenuBlur = defaultSelectionMenuBlur,
  });

  static const double defaultToolbarOpacity = 0.55;
  static const double defaultToolbarBlur = 16.0;
  static const double defaultPerformancePanelOpacity = 0.95;
  static const double defaultPerformancePanelBlur = 0.0;
  static const double defaultSelectionMenuOpacity = 1.0;
  static const double defaultSelectionMenuBlur = 0.0;

  /// Opacidade do fundo da barra de ferramentas flutuante.
  final double toolbarOpacity;

  /// Desfoque de fundo da barra de ferramentas flutuante, em pixels.
  final double toolbarBlur;

  /// Opacidade do fundo do painel de desempenho.
  final double performancePanelOpacity;

  /// Desfoque de fundo do painel de desempenho, em pixels.
  final double performancePanelBlur;

  /// Opacidade do fundo do menu de contexto da seleção.
  final double selectionMenuOpacity;

  /// Desfoque de fundo do menu de contexto da seleção, em pixels.
  final double selectionMenuBlur;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ViewerOverlayAppearance &&
            other.toolbarOpacity == toolbarOpacity &&
            other.toolbarBlur == toolbarBlur &&
            other.performancePanelOpacity == performancePanelOpacity &&
            other.performancePanelBlur == performancePanelBlur &&
            other.selectionMenuOpacity == selectionMenuOpacity &&
            other.selectionMenuBlur == selectionMenuBlur;
  }

  @override
  int get hashCode => Object.hash(
    toolbarOpacity,
    toolbarBlur,
    performancePanelOpacity,
    performancePanelBlur,
    selectionMenuOpacity,
    selectionMenuBlur,
  );
}
