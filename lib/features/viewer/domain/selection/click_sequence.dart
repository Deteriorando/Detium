import 'dart:ui' show Offset;

/// Ação disparada por vários cliques rápidos no mesmo ponto.
enum MultiClickAction { none, selectLine, selectParagraph }

/// Conta cliques primários consecutivos próximos no tempo e no espaço.
///
/// 3 cliques selecionam a linha; 4 ou mais selecionam o parágrafo.
class ClickSequenceTracker {
  ClickSequenceTracker({
    this.interval = const Duration(milliseconds: 500),
    this.maxDistance = 12,
  });

  final Duration interval;
  final double maxDistance;

  int _count = 0;
  Duration _lastTime = Duration.zero;
  Offset? _lastPosition;

  int get count => _count;

  /// Registra um clique no instante [timeStamp] e posição [position].
  ///
  /// Retorna [MultiClickAction.selectLine] no 3º clique,
  /// [MultiClickAction.selectParagraph] do 4º em diante e
  /// [MultiClickAction.none] antes disso.
  MultiClickAction registerClick(Duration timeStamp, Offset position) {
    final samePlace =
        _lastPosition != null &&
        (position - _lastPosition!).distance <= maxDistance;
    final inTime =
        _count > 0 &&
        timeStamp >= _lastTime &&
        timeStamp - _lastTime <= interval;

    _count = (samePlace && inTime) ? _count + 1 : 1;
    _lastTime = timeStamp;
    _lastPosition = position;
    if (_count == 3) return MultiClickAction.selectLine;
    if (_count >= 4) return MultiClickAction.selectParagraph;
    return MultiClickAction.none;
  }

  void reset() {
    _count = 0;
    _lastPosition = null;
  }
}
