import 'dart:async';
import 'dart:ui' show Offset;

import 'package:pdfrx/pdfrx.dart';

import '../../domain/pdf_engine.dart';
import 'selection_geometry.dart';

/// Estado e aplicação do arraste das alças de seleção de texto.
///
/// Controla tanto as alças nativas do pdfrx (início/fim do gesto) quanto as
/// alças desenhadas pela sobreposição do app, mantendo o controle de revisão
/// para descartar atualizações assíncronas obsoletas.
class SelectionHandleDragController {
  SelectionHandleDragController({
    required this.engine,
    required this.onChanged,
    required this.isCancelled,
  });

  final PdfEngine engine;
  final void Function() onChanged;
  final bool Function() isCancelled;

  bool _isPanning = false;
  bool _dragHandleAtStart = true;
  Offset? _dragHandleOffset;
  int _dragHandleRevision = 0;

  bool get isHandlePanning => _isPanning;

  /// Marca o início do gesto de uma alça nativa do pdfrx.
  void nativePanStart() {
    _isPanning = true;
  }

  /// Marca o fim do gesto de uma alça nativa do pdfrx.
  void nativePanEnd() {
    _isPanning = false;
  }

  /// Inicia o arraste de uma alça da sobreposição compartilhada.
  void beginDrag(PdfTextSelectionAnchor anchor, Offset documentPosition) {
    _isPanning = true;
    _dragHandleAtStart = anchor.type == PdfTextSelectionAnchorType.a;
    _dragHandleOffset = switch (anchor.type) {
      PdfTextSelectionAnchorType.a => anchor.rect.topLeft - documentPosition,
      PdfTextSelectionAnchorType.b => anchor.rect.bottomRight - documentPosition,
    };
    _dragHandleRevision++;
  }

  /// Atualiza a seleção enquanto uma alça da sobreposição é arrastada.
  void updateDrag(Offset documentPosition) {
    if (!_isPanning) return;
    final offset = _dragHandleOffset;
    if (offset == null) return;
    final controller = engine.pdfViewerController;
    if (!controller.isReady) return;
    final revision = ++_dragHandleRevision;
    unawaited(
      _applyDrag(
        controller,
        documentPosition + offset,
        _dragHandleAtStart,
        revision,
      ),
    );
  }

  Future<void> _applyDrag(
    PdfViewerController controller,
    Offset target,
    bool dragAtStart,
    int revision,
  ) async {
    final point = await SelectionGeometry.pointForDocumentPosition(
      controller,
      target,
      isCancelled: isCancelled,
    );
    if (point == null ||
        isCancelled() ||
        revision != _dragHandleRevision ||
        !_isPanning ||
        !controller.isReady) {
      return;
    }
    final delegate = controller.textSelectionDelegate;
    final range = delegate.textSelectionPointRange;
    if (range == null) return;
    final fixedPoint = dragAtStart ? range.end : range.start;
    final next = dragAtStart
        ? PdfTextSelectionRange.fromPoints(point, fixedPoint)
        : PdfTextSelectionRange.fromPoints(fixedPoint, point);
    final pointIsStart = point <= fixedPoint;
    await delegate.setTextSelectionPointRange(next);
    if (isCancelled() || revision != _dragHandleRevision || !_isPanning) {
      return;
    }
    // Ao atravessar a outra alça, o mesmo ponteiro passa a controlar a ponta
    // oposta da seleção (o pdfrx normaliza start/end ao aplicar o intervalo).
    _dragHandleAtStart = pointIsStart;
    onChanged();
  }

  /// Encerra o arraste da alça da sobreposição compartilhada.
  void endDrag() {
    _isPanning = false;
    _dragHandleOffset = null;
    _dragHandleRevision++;
  }

  /// Interrompe o arraste sem alterar a revisão (usado ao soltar ponteiros).
  void cancelPan() {
    _isPanning = false;
  }

  /// Limpa o estado pendente no descarte do controlador.
  void reset() {
    _dragHandleOffset = null;
  }
}
