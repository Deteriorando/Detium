/// Opacidade (0.0 a 1.0) do fundo de cada camada flutuante do visualizador.
///
/// O app calcula os valores a partir das preferências de transparência
/// (global ou local) e os injeta no leitor, que não conhece as configurações.
class ViewerOverlayOpacity {
  const ViewerOverlayOpacity({
    this.toolbar = defaultToolbar,
    this.performancePanel = defaultPerformancePanel,
    this.selectionMenu = defaultSelectionMenu,
  });

  static const double defaultToolbar = 0.55;
  static const double defaultPerformancePanel = 0.95;
  static const double defaultSelectionMenu = 1.0;

  /// Barra de ferramentas flutuante.
  final double toolbar;

  /// Painel de desempenho.
  final double performancePanel;

  /// Menu de contexto da seleção de texto.
  final double selectionMenu;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ViewerOverlayOpacity &&
            other.toolbar == toolbar &&
            other.performancePanel == performancePanel &&
            other.selectionMenu == selectionMenu;
  }

  @override
  int get hashCode => Object.hash(toolbar, performancePanel, selectionMenu);
}
