import 'package:flutter/foundation.dart';

import '../../domain/pdf_engine.dart';

/// Centraliza o registro, a atualização e a remoção dos listeners do
/// PdfRenderView, mantendo o gerenciamento de notificações separado
/// da lógica de estado e renderização do visualizador.
class PdfRenderViewListeners {
  PdfEngine _engine;
  final VoidCallback onEngineChanged;
  final VoidCallback onMarkingsChanged;
  final VoidCallback onScrollSettingsChanged;
  final VoidCallback onContextMenuSettingsChanged;

  Listenable? _markingsListenable;
  ValueListenable<double>? _mouseScrollAmount;
  ValueListenable<bool>? _contextMenuFollowsPdf;

  PdfRenderViewListeners({
    required this._engine,
    required this.onEngineChanged,
    required this.onMarkingsChanged,
    required this.onScrollSettingsChanged,
    required this.onContextMenuSettingsChanged,
    this._markingsListenable,
    this._mouseScrollAmount,
    this._contextMenuFollowsPdf,
  });

  /// Registra todos os listeners.
  void attach() {
    _engine.addListener(onEngineChanged);
    _markingsListenable?.addListener(onMarkingsChanged);
    _mouseScrollAmount?.addListener(onScrollSettingsChanged);
    _contextMenuFollowsPdf?.addListener(onContextMenuSettingsChanged);
  }

  /// Atualiza os listeners quando as dependências mudam.
  void update({
    required PdfEngine engine,
    required Listenable? markingsListenable,
    required ValueListenable<double>? mouseScrollAmount,
    required ValueListenable<bool>? contextMenuFollowsPdf,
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
  }

  /// Remove todos os listeners registrados.
  void dispose() {
    _engine.removeListener(onEngineChanged);
    _markingsListenable?.removeListener(onMarkingsChanged);
    _mouseScrollAmount?.removeListener(onScrollSettingsChanged);
    _contextMenuFollowsPdf?.removeListener(onContextMenuSettingsChanged);
  }
}
