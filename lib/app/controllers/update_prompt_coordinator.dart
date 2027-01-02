import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../features/update/domain/update_controller.dart';
import '../../features/update/presentation/update_dialog.dart';

/// Apresenta o diálogo de atualização quando o controlador sinaliza uma nova
/// revisão disponível, sem sobrepor diálogos já abertos.
class UpdatePromptCoordinator {
  UpdatePromptCoordinator({
    required this.controller,
    required this.navigatorKey,
    required this.isMounted,
  });

  final UpdateController? controller;
  final GlobalKey<NavigatorState> navigatorKey;
  final bool Function() isMounted;
  int _handledRevision = 0;
  bool _dialogVisible = false;

  void attach() {
    controller?.addListener(_onChanged);
  }

  void dispose() {
    controller?.removeListener(_onChanged);
  }

  void _onChanged() {
    final controller = this.controller;
    if (controller == null || !isMounted()) return;
    final revision = controller.dialogRevision;
    if (revision <= _handledRevision) return;
    _handledRevision = revision;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!isMounted()) return;
      _present(controller);
    });
  }

  void _present(UpdateController controller) {
    if (_dialogVisible || controller.phase != UpdatePhase.available) return;
    final navigator = navigatorKey.currentState;
    final context = navigatorKey.currentContext;
    if (navigator == null || context == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (isMounted()) _present(controller);
      });
      return;
    }
    _dialogVisible = true;
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => UpdateDialog(controller: controller),
      ).whenComplete(() {
        _dialogVisible = false;
      }),
    );
  }
}
