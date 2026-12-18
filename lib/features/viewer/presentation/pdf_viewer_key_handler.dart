import 'dart:async';

import 'package:flutter/services.dart';

import '../domain/pdf_engine.dart';
import 'keyboard_zoom.dart';
import 'selection/pdf_selection_controller.dart';

/// Traduz atalhos do leitor em ações de zoom e seleção de texto.
class PdfViewerKeyHandler {
  const PdfViewerKeyHandler({
    required this.engine,
    required this.selection,
  });

  final PdfEngine engine;
  final PdfSelectionController selection;

  bool? handleKey(LogicalKeyboardKey key, bool isRealKeyPress) {
    if (handleZoomShortcut(engine, key)) return true;
    if (key == LogicalKeyboardKey.escape) {
      if (!isRealKeyPress) return true;
      if (selection.clearSelection()) return true;
      return null;
    }
    final keyboard = HardwareKeyboard.instance;
    final commandPressed =
        keyboard.isControlPressed || keyboard.isMetaPressed;
    if (!commandPressed) return null;
    if (key == LogicalKeyboardKey.keyC) {
      if (isRealKeyPress) unawaited(selection.copySelection());
      return true;
    }
    if (key == LogicalKeyboardKey.keyA) {
      if (isRealKeyPress && engine.isSelection) selection.selectAll();
      return true;
    }
    return null;
  }
}
