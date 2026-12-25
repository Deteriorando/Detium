import 'package:material_ui/material_ui.dart';

import '../domain/drawing_controller.dart';

/// Entrega o [DrawingController] ao leitor e reconstrói quem o usa.
class DrawingScope extends InheritedNotifier<DrawingController> {
  const DrawingScope({
    super.key,
    required DrawingController controller,
    required super.child,
  }) : super(notifier: controller);

  static DrawingController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DrawingScope>()?.notifier;
}
