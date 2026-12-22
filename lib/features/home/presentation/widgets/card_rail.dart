import 'package:material_ui/material_ui.dart';

/// Grade horizontal de cartões quadrados com carregamento sob demanda.
///
/// A quantidade de cartões visíveis se adapta à largura disponível, mas a
/// rolagem continua horizontal em todas as plataformas.
class CardRail extends StatelessWidget {
  const CardRail({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  static const double spacing = 12;

  static double cardExtentFor(double width) {
    final visible = width >= 1000
        ? 5.0
        : width >= 760
        ? 4.0
        : width >= 520
        ? 3.0
        : 2.2;
    final slots = visible.ceil();
    final available = width - spacing * (slots - 1);
    return (available / visible).clamp(112.0, 190.0);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final extent = cardExtentFor(constraints.maxWidth);
        return SizedBox(
          height: extent,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: itemCount,
            separatorBuilder: (_, _) => const SizedBox(width: spacing),
            itemBuilder: (context, index) {
              return SizedBox.square(
                dimension: extent,
                child: itemBuilder(context, index),
              );
            },
          ),
        );
      },
    );
  }
}
