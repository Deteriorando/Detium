import 'package:material_ui/material_ui.dart';

/// Categorias do painel lateral do leitor.
enum PanelCategory { annotations, markings }

/// Disponibilizado pelo leitor quando há anotações e marcações, para que os
/// dois conteúdos se comportem como um único painel.
class PanelCategoryScope extends InheritedWidget {
  const PanelCategoryScope({
    super.key,
    required this.onSelect,
    required super.child,
  });

  final ValueChanged<PanelCategory> onSelect;

  static PanelCategoryScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PanelCategoryScope>();

  @override
  bool updateShouldNotify(PanelCategoryScope oldWidget) =>
      onSelect != oldWidget.onSelect;
}

/// As categorias no topo do painel: ícone, título embaixo e uma linha sob a
/// selecionada, sem bordas.
class PanelCategoryBar extends StatelessWidget {
  const PanelCategoryBar({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final PanelCategory selected;
  final ValueChanged<PanelCategory> onSelect;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      key: ValueKey(selected),
      length: PanelCategory.values.length,
      initialIndex: selected.index,
      child: TabBar(
        // A linha de separação fica por conta do painel.
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        onTap: (index) {
          final category = PanelCategory.values[index];
          if (category != selected) onSelect(category);
        },
        // Mesma ordem de [PanelCategory].
        tabs: const [
          Tab(
            key: ValueKey('panel-category-annotations'),
            height: 60,
            icon: Icon(Icons.edit_note),
            iconMargin: EdgeInsets.only(bottom: 4),
            text: 'Anotações',
          ),
          Tab(
            key: ValueKey('panel-category-markings'),
            height: 60,
            icon: Icon(Icons.highlight_alt_rounded),
            iconMargin: EdgeInsets.only(bottom: 4),
            text: 'Marcações',
          ),
        ],
      ),
    );
  }
}
