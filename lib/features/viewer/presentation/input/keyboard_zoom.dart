import 'package:flutter/services.dart';

import '../../domain/pdf_engine.dart';

/// Trata os atalhos de zoom do teclado.
///
/// Atalhos: Ctrl/Cmd + `+`/`=` (aumentar), Ctrl/Cmd + `-` (diminuir) e
/// Ctrl/Cmd + `0` (voltar a 100%). Usa os mesmos passos e limites da barra
/// flutuante. Retorna `true` quando a tecla foi consumida.
///
/// [modifierPressed] existe para testes; em produção usa o estado real do
/// teclado (Ctrl ou Cmd pressionado).
bool handleZoomShortcut(
  PdfEngine engine,
  LogicalKeyboardKey key, {
  bool Function()? modifierPressed,
}) {
  final isModifierPressed =
      modifierPressed ??
      () {
        final keyboard = HardwareKeyboard.instance;
        return keyboard.isControlPressed || keyboard.isMetaPressed;
      };
  if (!isModifierPressed()) return false;

  if (key == LogicalKeyboardKey.equal ||
      key == LogicalKeyboardKey.add ||
      key == LogicalKeyboardKey.numpadAdd) {
    engine.zoomIn();
    return true;
  }
  if (key == LogicalKeyboardKey.minus ||
      key == LogicalKeyboardKey.numpadSubtract) {
    engine.zoomOut();
    return true;
  }
  if (key == LogicalKeyboardKey.digit0 || key == LogicalKeyboardKey.numpad0) {
    engine.resetZoom();
    return true;
  }
  return false;
}
