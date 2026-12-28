import 'package:flutter/foundation.dart';

import '../../domain/pdf_engine.dart';
import '../../domain/selection_behavior.dart';

/// Centraliza o registro, a atualização e a remoção dos listeners do
/// PdfRenderView, mantendo o gerenciamento de notificações separado
/// da lógica de estado e renderização do visualizador.
class PdfRenderViewListeners {
  PdfEngine _engine;
  final VoidCallback onEngineChanged;
  final VoidCallback onMarkingsChanged;
  final VoidCallback onScrollSettingsChanged;
  final VoidCallback onContextMenuSettingsChanged;
  final VoidCallback onSelectionSettingsChanged;

  Listenable? _markingsListenable;
  ValueListenable<double>? _mouseScrollAmount;
  ValueListenable<bool>? _contextMenuFollowsPdf;
  ValueListenable<PdfSelectionBehavior>? _selectionBehavior;

  PdfRenderViewListeners({
    required this._engine,
    required this.onEngineChanged,
    required this.onMarkingsChanged,
    required this.onScrollSettingsChanged,
    required this.onContextMenuSettingsChanged,
    required this.onSelectionSettingsChanged,
    this._markingsListenable,
    this._mouseScrollAmount,
    this._contextMenuFollowsPdf,
    this._selectionBehavior,
  });

  /// Registra todos os listeners.
  void attach() {
    _engine.addListener(onEngineChanged);
    _markingsListenable?.addListener(onMarkingsChanged);
    _mouseScrollAmount?.addListener(onScrollSettingsChanged);
    _contextMenuFollowsPdf?.addListener(onContextMenuSettingsChanged);
    _selectionBehavior?.addListener(onSelectionSettingsChanged);
  }

  /// Atualiza os listeners quando as dependências mudam.
  void update({
    required PdfEngine engine,
    required Listenable? markingsListenable,
    required ValueListenable<double>? mouseScrollAmount,
    required ValueListenable<bool>? contextMenuFollowsPdf,
    ValueListenable<PdfSelectionBehavior>? selectionBehavior,
  }) {
    if (_engine != engine) {
      _engine.removeListener(onEngineChanged);
      _engine = engine;
      _engine.addListener(onEngineChanged);
    }

    if (_markingsListenable != markingsListenable) {
      _markingsListenable?.removeListener(onMarkingsChanged);
      markingsListenable?.addListener(onMarkingsChanged);
      _markingsListenable = markingsListenable;
    }

    if (_mouseScrollAmount != mouseScrollAmount) {
      _mouseScrollAmount?.removeListener(onScrollSettingsChanged);
      mouseScrollAmount?.addListener(onScrollSettingsChanged);
      _mouseScrollAmount = mouseScrollAmount;
    }

    if (_contextMenuFollowsPdf != contextMenuFollowsPdf) {
      _contextMenuFollowsPdf?.removeListener(onContextMenuSettingsChanged);
      contextMenuFollowsPdf?.addListener(onContextMenuSettingsChanged);
      _contextMenuFollowsPdf = contextMenuFollowsPdf;
    }

    if (_selectionBehavior != selectionBehavior) {
      _selectionBehavior?.removeListener(onSelectionSettingsChanged);
      selectionBehavior?.addListener(onSelectionSettingsChanged);
      _selectionBehavior = selectionBehavior;
    }
  }

  /// Remove todos os listeners registrados.
  void dispose() {
    _engine.removeListener(onEngineChanged);
    _markingsListenable?.removeListener(onMarkingsChanged);
    _mouseScrollAmount?.removeListener(onScrollSettingsChanged);
    _contextMenuFollowsPdf?.removeListener(onContextMenuSettingsChanged);
    _selectionBehavior?.removeListener(onSelectionSettingsChanged);
  }
}
