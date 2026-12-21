import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

/// Aplica o desfoque de fundo (blur) configurável a um componente flutuante.
///
/// Com [blur] igual ou menor que zero o widget não cria `BackdropFilter`,
/// evitando custo de composição desnecessário. Quando [borderRadius] é
/// informado, o conteúdo também é recortado nesse arredondamento.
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
    Widget result = child;
    if (blur > 0) {
      result = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: result,
      );
    }
    final radius = borderRadius;
    if (radius != null) {
      result = ClipRRect(borderRadius: radius, child: result);
    }
    return result;
  }
}
