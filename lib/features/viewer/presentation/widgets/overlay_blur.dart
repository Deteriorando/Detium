import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

/// Aplica o desfoque de fundo (blur) configurável a um componente flutuante.
///
/// Com [blur] igual ou menor que zero o widget não cria `BackdropFilter`,
/// evitando custo de composição desnecessário. Sempre que há desfoque o
/// filtro é recortado para não pintar além da forma do componente: usa o
/// arredondamento informado em [borderRadius] ou um recorte retangular quando
/// o componente não é arredondado.
class OverlayBlur extends StatelessWidget {
  const OverlayBlur({
    super.key,
    required this.blur,
    required this.child,
    this.borderRadius,
  });

  final double blur;
  final BorderRadius? borderRadius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius;
    Widget result = child;
    if (blur > 0) {
      result = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: result,
      );
      return radius != null
          ? ClipRRect(
              borderRadius: radius,
              clipBehavior: Clip.antiAlias,
              child: result,
            )
          : ClipRect(child: result);
    }
    if (radius != null) {
      result = ClipRRect(
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: result,
      );
    }
    return result;
  }
}
