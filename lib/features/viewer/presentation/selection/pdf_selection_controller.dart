import 'dart:async';
import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:flutter/gestures.dart'
    show
        PointerCancelEvent,
        PointerDeviceKind,
        PointerDownEvent,
        PointerMoveEvent,
        PointerUpEvent,
        kPrecisePointerHitSlop,
        kPrimaryButton,
        kSecondaryButton,
        kTouchSlop;
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter/widgets.dart' show BuildContext, Rect;
import 'package:pdfrx/pdfrx.dart';

import '../../domain/selection/click_sequence.dart';
import '../../domain/pdf_engine.dart';
import '../../domain/selection/selection_markup.dart';
import '../../domain/selection/text_selection_range.dart';

typedef SelectionMessageCallback = void Function(String message);
typedef SelectionClipboardWriter = Future<void> Function(String text);

/// Estado e ações de seleção de texto do leitor.
///
/// Concentra a contagem de cliques (palavra/linha/parágrafo), a limpeza no
/// clique simples, a cópia para a área de transferência e a seleção total.
class PdfSelectionController extends ChangeNotifier {
  PdfSelectionController({
    required this.engine,
    required this.onMessage,
    SelectionClipboardWriter? writeClipboard,
    DateTime Function()? now,
  }) : _writeClipboard = writeClipboard ?? _writeClipboardData,
       _now = now ?? DateTime.now;

  static Future<void> _writeClipboardData(String text) {
    return Clipboard.setData(ClipboardData(text: text));
  }

  final PdfEngine engine;
  final SelectionMessageCallback onMessage;
  final SelectionClipboardWriter _writeClipboard;
  final DateTime Function() _now;
  final ClickSequenceTracker _clickTracker = ClickSequenceTracker();
  final Set<int> _contextMenuPointers = <int>{};
  final Set<int> _selectingPointers = <int>{};
  _TapSuppression? _pendingTapSuppression;
  _PendingClick? _pendingClick;
  int _contextMenuSessionId = 0;
  bool _isHandlePanning = false;
  PointerDeviceKind? _lastPointerKind;
  bool _dragHandleAtStart = true;
  Offset? _dragHandleOffset;
  int _dragHandleRevision = 0;
  bool _contextMenuDismissed = false;
  bool _contextMenuRequested = false;
  Offset? _contextMenuDocumentPosition;
  bool _disposed = false;

  /// Identifica uma nova abertura do menu de contexto; usado para fixar a
  /// posição do menu na tela sem que ele acompanhe o documento ao rolar.
  int get contextMenuSessionId => _contextMenuSessionId;

  /// True enquanto uma seleção contínua/arraste de texto está em andamento.
  bool get isSelecting => _selectingPointers.isNotEmpty || _isHandlePanning;

  /// True enquanto uma das alças de seleção personalizadas está sendo
  /// arrastada.
  bool get isHandlePanning => _isHandlePanning;

  /// O pdfrx só exibe as próprias alças para toque. Fora do toque (mouse,
  /// caneta ou seleção programática no desktop), o visualizador desenha as
  /// alças compartilhadas pela sobreposição do app.
  bool get usesNativeTouchSelectionHandles =>
      _lastPointerKind == PointerDeviceKind.touch;

  /// True quando há um trecho selecionado e o menu ainda não foi dispensado.
  bool get hasActiveSelection {
    if (_disposed) return false;
    final controller = engine.pdfViewerController;
    if (!controller.isReady) return false;
    final delegate = controller.textSelectionDelegate;
    return delegate.isTextSelectionEnabled && delegate.hasSelectedText;
  }

  /// Regra de exibição da caixa de contexto: seleção ativa (ou menu pedido
  /// explicitamente com botão direito/long press) e sem interação contínua de
  /// seleção em andamento.
  bool get shouldShowContextMenu =>
      !_disposed &&
      engine.isSelection &&
      !_contextMenuDismissed &&
      !isSelecting &&
      (hasActiveSelection || _contextMenuRequested);

  /// Fecha a caixa de contexto atual sem remover a seleção.
  void dismissContextMenu() {
    if (_disposed || _contextMenuDismissed) return;
    _contextMenuDismissed = true;
    _notifyChanged();
  }

  /// Notifica ouvintes quando a seleção pode ter mudado por ação externa.
  void handleTextSelectionChange(PdfTextSelection selection) {
    if (_disposed) return;
    _notifyChanged();
  }

  void handleSelectionHandlePanStart(PdfTextSelectionAnchor anchor) {
    if (_disposed) return;
    _isHandlePanning = true;
    _contextMenuDismissed = false;
    _notifyChanged();
  }

  void handleSelectionHandlePanEnd(PdfTextSelectionAnchor anchor) {
    if (_disposed) return;
    _isHandlePanning = false;
    _notifyChanged();
  }

  /// Inicia o arraste de uma alça da sobreposição compartilhada.
  void beginSelectionHandleDrag(
    PdfTextSelectionAnchor anchor,
    Offset documentPosition,
  ) {
    if (_disposed) return;
    _isHandlePanning = true;
    _dragHandleAtStart = anchor.type == PdfTextSelectionAnchorType.a;
    _dragHandleOffset = switch (anchor.type) {
      PdfTextSelectionAnchorType.a => anchor.rect.topLeft - documentPosition,
      PdfTextSelectionAnchorType.b =>
        anchor.rect.bottomRight - documentPosition,
    };
    _dragHandleRevision++;
    _contextMenuDismissed = false;
    _notifyChanged();
  }

  /// Atualiza a seleção enquanto uma alça da sobreposição é arrastada.
  void updateSelectionHandleDrag(Offset documentPosition) {
    if (_disposed || !_isHandlePanning) return;
    final offset = _dragHandleOffset;
    if (offset == null) return;
    final controller = engine.pdfViewerController;
    if (!controller.isReady) return;
    final revision = ++_dragHandleRevision;
    unawaited(
      _applySelectionHandleDrag(
        controller,
        documentPosition + offset,
        _dragHandleAtStart,
        revision,
      ),
    );
  }

  Future<void> _applySelectionHandleDrag(
    PdfViewerController controller,
    Offset target,
    bool dragAtStart,
    int revision,
  ) async {
    final point = await _selectionPointForDocumentPosition(controller, target);
    if (point == null ||
        _disposed ||
        revision != _dragHandleRevision ||
        !_isHandlePanning ||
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
    if (_disposed || revision != _dragHandleRevision || !_isHandlePanning) {
      return;
    }
    // Ao atravessar a outra alça, o mesmo ponteiro passa a controlar a ponta
    // oposta da seleção (o pdfrx normaliza start/end ao aplicar o intervalo).
    _dragHandleAtStart = pointIsStart;
    _notifyChanged();
  }

  /// Encerra o arraste da alça da sobreposição compartilhada.
  void endSelectionHandleDrag() {
    if (_disposed) return;
    _isHandlePanning = false;
    _dragHandleOffset = null;
    _dragHandleRevision++;
    _notifyChanged();
  }

  /// Atualiza o estado observável após alterações externas (ex.: testes).
  void refreshSelectionState() {
    if (_disposed) return;
    _notifyChanged();
  }

  @override
  void dispose() {
    _disposed = true;
    _clickTracker.reset();
    _contextMenuPointers.clear();
    _selectingPointers.clear();
    _pendingTapSuppression = null;
    _pendingClick = null;
    _dragHandleOffset = null;
    super.dispose();
  }

  /// Marca um ponteiro que começou sobre o menu de contexto, para que o
  /// clique em "Copiar"/"Anotar"/"Marcar" não limpe a seleção no pointer up.
  void notePointerOnContextMenu(int pointer) {
    if (_disposed) return;
    _contextMenuPointers.add(pointer);
  }

  /// Conta cliques primários e dispara linha (3º) ou parágrafo (4º+) no
  /// pointer down, antes que o reconhecimento de gestos do pdfrx atrase a ação.
  void handlePointerDown(PointerDownEvent event) {
    if (_disposed) return;
    _lastPointerKind = event.kind;
    final startedOnContextMenu = _contextMenuPointers.remove(event.pointer);
    if ((event.buttons & kSecondaryButton) != 0 &&
        !startedOnContextMenu &&
        engine.isSelection) {
      _contextMenuSessionId++;
      _contextMenuDismissed = false;
      _notifyChanged();
    }
    if ((event.buttons & kPrimaryButton) == 0 || !engine.isSelection) {
      _resetClickTracking();
      return;
    }
    if (startedOnContextMenu) {
      _pendingClick = null;
      return;
    }
    _selectingPointers.add(event.pointer);
    _contextMenuDismissed = false;
    _contextMenuRequested = false;
    _contextMenuDocumentPosition = null;
    _notifyChanged();
    final controller = engine.pdfViewerController;
    if (!controller.isReady) {
      _pendingClick = null;
      return;
    }
    _pendingTapSuppression = null;
    final action = _clickTracker.registerClick(event.timeStamp, event.position);
    _pendingClick = _PendingClick(
      pointer: event.pointer,
      downPosition: event.position,
      clickCount: _clickTracker.count,
    );
    if (action == MultiClickAction.none) return;
    final docPosition = controller.globalToDocument(event.position);
    if (docPosition == null) return;
    _pendingTapSuppression = _TapSuppression(docPosition, _now());
    unawaited(
      _selectTextUnitAtPosition(
        controller,
        docPosition,
        paragraph: action == MultiClickAction.selectParagraph,
      ),
    );
  }

  void handlePointerMove(PointerMoveEvent event) {
    if (_disposed) return;
    final pending = _pendingClick;
    if (pending == null || pending.pointer != event.pointer) return;
    if ((event.position - pending.downPosition).distance >
        _clickSlop(event.kind)) {
      pending.exceededSlop = true;
    }
  }

  void _releaseSelectingPointer(int pointer) {
    final removed = _selectingPointers.remove(pointer);
    if (_selectingPointers.isEmpty) _isHandlePanning = false;
    if (removed) _notifyChanged();
  }

  /// Limpa a seleção no fim de um clique simples, sem esperar o timeout do
  /// duplo clique do `GestureDetector` do pdfrx (~300 ms).
  void handlePointerUp(PointerUpEvent event) {
    if (_disposed) return;
    _contextMenuPointers.remove(event.pointer);
    _releaseSelectingPointer(event.pointer);
    final pending = _pendingClick;
    if (pending == null || pending.pointer != event.pointer) return;
    _pendingClick = null;
    final controller = engine.pdfViewerController;
    if (!controller.isReady || !engine.isSelection) return;
    if (pending.clickCount != 1 || pending.exceededSlop) {
      if (pending.exceededSlop) _clickTracker.reset();
      return;
    }
    if ((event.position - pending.downPosition).distance >
        _clickSlop(event.kind)) {
      _clickTracker.reset();
      return;
    }
    final delegate = controller.textSelectionDelegate;
    if (!delegate.hasSelectedText) return;
    _clearSelection(delegate);
  }

  void _clearSelection(PdfTextSelectionDelegate delegate) {
    final future = delegate.clearTextSelection();
    _notifyChanged();
    unawaited(future.then((_) => _notifyChanged()));
  }

  void handlePointerCancel(PointerCancelEvent event) {
    if (_disposed) return;
    _contextMenuPointers.remove(event.pointer);
    _releaseSelectingPointer(event.pointer);
    if (_pendingClick?.pointer == event.pointer) {
      _clickTracker.reset();
      _pendingClick = null;
    }
  }

  static double _clickSlop(PointerDeviceKind kind) {
    return kind == PointerDeviceKind.mouse
        ? kPrecisePointerHitSlop
        : kTouchSlop;
  }

  bool handleGeneralTap(
    PdfViewerController controller,
    PdfViewerGeneralTapHandlerDetails details,
  ) {
    if (_disposed || !engine.isSelection) {
      _resetClickTracking();
      return false;
    }
    if (details.type == PdfViewerGeneralTapType.longPress ||
        details.type == PdfViewerGeneralTapType.secondaryTap) {
      if (details.type == PdfViewerGeneralTapType.longPress) {
        _contextMenuSessionId++;
      }
      _contextMenuDismissed = false;
      _contextMenuDocumentPosition = details.documentPosition;
      // No long press sobre texto ainda não selecionado o pdfrx seleciona a
      // palavra; o menu aparece pela seleção. Nos demais casos o menu é pedido
      // explicitamente (ex.: botão direito em área vazia -> "Selecionar tudo").
      _contextMenuRequested =
          details.type == PdfViewerGeneralTapType.secondaryTap ||
          details.tapOn != PdfViewerPart.nonSelectedText;
      _resetClickTracking();
      _notifyChanged();
      return false;
    }
    if (details.type == PdfViewerGeneralTapType.tap) {
      final pending = _pendingTapSuppression;
      if (pending != null) {
        _pendingTapSuppression = null;
        if (_now().difference(pending.at) <=
                const Duration(milliseconds: 400) &&
            (details.documentPosition - pending.position).distance <= 24) {
          return true;
        }
      }
      return false;
    }
    if (details.type != PdfViewerGeneralTapType.doubleTap) return false;
    if (details.tapOn == PdfViewerPart.background) return false;
    // A partir do 3º clique a seleção por linha/parágrafo já foi aplicada no
    // pointer down; impede que o duplo clique do pdfrx troque por uma palavra.
    if (_clickTracker.count >= 3) return true;
    _contextMenuDismissed = false;
    _contextMenuRequested = false;
    _contextMenuDocumentPosition = null;
    unawaited(_selectWordAndRefresh(controller, details.documentPosition));
    return true;
  }

  Future<void> _selectWordAndRefresh(
    PdfViewerController controller,
    Offset documentPosition,
  ) async {
    await controller.textSelectionDelegate.selectWord(documentPosition);
    if (_disposed) return;
    _notifyChanged();
  }

  void selectAll() {
    final controller = engine.pdfViewerController;
    if (!controller.isReady) return;
    _contextMenuDismissed = false;
    _contextMenuRequested = false;
    _contextMenuDocumentPosition = null;
    final future = controller.textSelectionDelegate.selectAllText();
    _notifyChanged();
    unawaited(future.then((_) => _notifyChanged()));
  }

  /// Limpa a seleção atual; retorna `true` quando havia algo selecionado.
  bool clearSelection() {
    final controller = engine.pdfViewerController;
    if (!controller.isReady) return false;
    final delegate = controller.textSelectionDelegate;
    if (!delegate.hasSelectedText) return false;
    _contextMenuRequested = false;
    _contextMenuDocumentPosition = null;
    _clearSelection(delegate);
    return true;
  }

  Future<void> copySelection() async {
    if (_disposed) return;
    final controller = engine.pdfViewerController;
    if (!controller.isReady) return;
    final delegate = controller.textSelectionDelegate;
    if (!delegate.hasSelectedText) return;
    if (!delegate.isCopyAllowed) {
      _showMessage('Este PDF não permite copiar texto.');
      return;
    }
    final text = await delegate.getSelectedText();
    if (_disposed || text.isEmpty) return;
    await _writeClipboard(text);
    if (_disposed) return;
    _showMessage('Texto copiado.');
  }

  /// Devolve o texto selecionado (sem espaços nas pontas), ou `null` quando
  /// não há seleção/documento pronto. Usado para criar anotações.
  Future<String?> selectedText() async {
    if (_disposed) return null;
    final controller = engine.pdfViewerController;
    if (!controller.isReady) return null;
    final delegate = controller.textSelectionDelegate;
    if (!delegate.hasSelectedText) return null;
    final text = (await delegate.getSelectedText()).trim();
    if (_disposed || text.isEmpty) return null;
    return text;
  }

  /// Devolve o texto selecionado com a geometria de cada página.
  ///
  /// A geometria é usada pelas marcações (marca-texto) para desenhar os
  /// retângulos sobre o PDF em qualquer zoom. Retorna `null` quando não há
  /// documento pronto, seleção ou texto útil.
  Future<SelectionMarkup?> selectedMarkup() async {
    if (_disposed) return null;
    final controller = engine.pdfViewerController;
    if (!controller.isReady) return null;
    final delegate = controller.textSelectionDelegate;
    if (!delegate.hasSelectedText) return null;

    final ranges = await delegate.getSelectedTextRanges();
    if (_disposed || ranges.isEmpty) return null;

    final spans = <SelectionSpan>[];
    for (final range in ranges) {
      final rects = <PdfRect>[
        for (final fragment in range.enumerateFragmentBoundingRects())
          if (fragment.bounds.isNotEmpty) fragment.bounds,
      ];
      if (rects.isNotEmpty) {
        spans.add(SelectionSpan(page: range.pageNumber, rects: rects));
      }
    }

    final text = ranges.map((range) => range.text).join().trim();
    if (text.isEmpty) return null;
    return SelectionMarkup(
      text: text,
      spans: List<SelectionSpan>.unmodifiable(spans),
    );
  }

  /// Calcula as âncoras locais do menu a partir dos pontos da seleção atual.
  ///
  /// No comportamento padrão devolve a âncora principal logo abaixo do início
  /// do trecho. Na seleção avançada devolve os dois cantos da seleção para o
  /// painel se posicionar acima, abaixo ou no centro da área visível.
  ({Offset anchorA, Offset? anchorB}) contextMenuAnchors(
    BuildContext context,
    PdfViewerController controller, {
    bool advanced = false,
  }) {
    const fallback = (anchorA: Offset(16, 16), anchorB: null);
    if (!controller.isReady) return fallback;
    final delegate = controller.textSelectionDelegate;
    if (!hasActiveSelection) {
      final position = _contextMenuDocumentPosition;
      if (position != null) {
        try {
          final local = delegate.doc2local.offsetToLocal(context, position);
          if (local != null) return (anchorA: local, anchorB: null);
        } catch (_) {}
      }
      return fallback;
    }
    PdfTextSelectionRange? range;
    try {
      range = delegate.textSelectionPointRange;
    } catch (_) {
      range = null;
    }
    if (range == null) return fallback;

    Rect? startRect;
    Rect? endRect;
    try {
      startRect = _localSelectionPointRect(
        context,
        controller,
        delegate,
        range.start,
      );
      endRect = _localSelectionPointRect(
        context,
        controller,
        delegate,
        range.end,
      );
    } catch (_) {
      startRect = null;
      endRect = null;
    }
    if (startRect == null && endRect == null) return fallback;
    final start = startRect ?? endRect!;
    final end = endRect ?? start;

    if (advanced) {
      return (
        anchorA: Offset(start.left, start.top),
        anchorB: Offset(end.right, end.bottom),
      );
    }
    return (anchorA: Offset(start.left, start.bottom + 6), anchorB: null);
  }

  /// Devolve as âncoras completas (geometria e página) da seleção atual.
  ///
  /// Usadas pelas alças desenhadas pela sobreposição do app quando o pdfrx não
  /// exibe as alças nativas (mouse/caneta no desktop).
  ({PdfTextSelectionAnchor anchorA, PdfTextSelectionAnchor anchorB})?
  selectionAnchors(PdfViewerController controller) {
    if (_disposed || !controller.isReady) return null;
    final delegate = controller.textSelectionDelegate;
    if (!delegate.hasSelectedText) return null;
    PdfTextSelectionRange? range;
    try {
      range = delegate.textSelectionPointRange;
    } catch (_) {
      range = null;
    }
    if (range == null) return null;
    final anchorA = _selectionAnchorForPoint(
      controller,
      range.start,
      PdfTextSelectionAnchorType.a,
    );
    final anchorB = _selectionAnchorForPoint(
      controller,
      range.end,
      PdfTextSelectionAnchorType.b,
    );
    if (anchorA == null || anchorB == null) return null;
    return (anchorA: anchorA, anchorB: anchorB);
  }

  PdfTextSelectionAnchor? _selectionAnchorForPoint(
    PdfViewerController controller,
    PdfTextSelectionPoint point,
    PdfTextSelectionAnchorType type,
  ) {
    final pageNumber = point.text.pageNumber;
    if (pageNumber < 1 ||
        pageNumber > controller.pages.length ||
        pageNumber > controller.layout.pageLayouts.length) {
      return null;
    }
    final charRects = point.text.charRects;
    if (charRects.isEmpty) return null;
    final index = point.index.clamp(0, charRects.length - 1);
    final page = controller.pages[pageNumber - 1];
    final pageRect = controller.layout.pageLayouts[pageNumber - 1];
    final rect = charRects[index].toRectInDocument(
      page: page,
      pageRect: pageRect,
    );
    final direction =
        point.text.getFragmentForTextIndex(index)?.direction ??
        PdfTextDirection.ltr;
    return PdfTextSelectionAnchor(rect, direction, type, point.text, index);
  }

  FutureOr<PdfTextSelectionPoint?> _selectionPointForDocumentPosition(
    PdfViewerController controller,
    Offset documentPosition,
  ) {
    return controller.useDocument<PdfTextSelectionPoint?>((document) async {
      if (_disposed || !controller.isReady) return null;
      final pages = controller.pages;
      final layouts = controller.layout.pageLayouts;
      final count = pages.length < layouts.length
          ? pages.length
          : layouts.length;
      if (count == 0) return null;
      var pageIndex = -1;
      for (var i = 0; i < count; i++) {
        if (layouts[i].contains(documentPosition)) {
          pageIndex = i;
          break;
        }
      }
      if (pageIndex < 0) {
        var bestDistance = double.infinity;
        for (var i = 0; i < count; i++) {
          final distance = _distanceSquaredToRect(layouts[i], documentPosition);
          if (distance < bestDistance) {
            bestDistance = distance;
            pageIndex = i;
          }
        }
      }
      if (pageIndex < 0) return null;
      final page = pages[pageIndex];
      if (!page.isLoaded) return null;
      final text = await PdfPageTextCache.forDocument(document).load(page);
      if (_disposed ||
          !controller.isReady ||
          !identical(controller.document, document) ||
          text.charRects.isEmpty) {
        return null;
      }
      final pageRect = layouts[pageIndex];
      final pagePoint = (documentPosition - pageRect.topLeft).toPdfPoint(
        page: page,
        scaledPageSize: pageRect.size,
      );
      var bestIndex = 0;
      var bestDistance = double.infinity;
      var top = -double.infinity;
      var bottom = double.infinity;
      for (var i = 0; i < text.charRects.length; i++) {
        final rect = text.charRects[i];
        top = top > rect.top ? top : rect.top;
        bottom = bottom < rect.bottom ? bottom : rect.bottom;
        final distance = rect.distanceSquaredTo(pagePoint);
        if (distance < bestDistance) {
          bestDistance = distance;
          bestIndex = i;
        }
      }
      // Nas margens da página, segue a ordem do texto até o limite da página,
      // como o arraste nativo das alças do pdfrx.
      if (pagePoint.y > top) bestIndex = 0;
      if (pagePoint.y < bottom) bestIndex = text.charRects.length - 1;
      return PdfTextSelectionPoint(text, bestIndex);
    });
  }

  static double _distanceSquaredToRect(Rect rect, Offset point) {
    final dx = point.dx < rect.left
        ? rect.left - point.dx
        : point.dx > rect.right
        ? point.dx - rect.right
        : 0.0;
    final dy = point.dy < rect.top
        ? rect.top - point.dy
        : point.dy > rect.bottom
        ? point.dy - rect.bottom
        : 0.0;
    return dx * dx + dy * dy;
  }

  Rect? _localSelectionPointRect(
    BuildContext context,
    PdfViewerController controller,
    PdfTextSelectionDelegate delegate,
    PdfTextSelectionPoint point,
  ) {
    final pageNumber = point.text.pageNumber;
    if (pageNumber < 1 ||
        pageNumber > controller.pages.length ||
        pageNumber > controller.layout.pageLayouts.length) {
      return null;
    }
    final charRects = point.text.charRects;
    if (charRects.isEmpty) return null;
    final index = point.index.clamp(0, charRects.length - 1);
    final rect = charRects[index].toRectInDocument(
      page: controller.pages[pageNumber - 1],
      pageRect: controller.layout.pageLayouts[pageNumber - 1],
    );
    return delegate.doc2local.rectToLocal(context, rect);
  }

  Future<void> _selectTextUnitAtPosition(
    PdfViewerController controller,
    Offset documentPosition, {
    required bool paragraph,
  }) async {
    await controller.useDocument<void>((document) async {
      final pageIndex = controller.layout.pageLayouts.indexWhere(
        (rect) => rect.contains(documentPosition),
      );
      if (pageIndex < 0 || pageIndex >= document.pages.length) return;
      final page = document.pages[pageIndex];
      if (!page.isLoaded) return;
      final text = await PdfPageTextCache.forDocument(document).load(page);
      if (_disposed ||
          !controller.isReady ||
          !identical(controller.document, document)) {
        return;
      }
      final pageRect = controller.layout.pageLayouts[pageIndex];
      final point = documentPosition
          .translate(-pageRect.left, -pageRect.top)
          .toPdfPoint(page: page, scaledPageSize: pageRect.size);
      final index = findClosestTextIndex(text, point);
      if (index == null) return;
      final range = paragraph
          ? selectParagraphAt(text, index)
          : selectLineAt(text, index);
      if (range == null) return;
      await controller.textSelectionDelegate.setTextSelectionPointRange(
        PdfTextSelectionRange.fromPoints(
          PdfTextSelectionPoint(text, range.start),
          PdfTextSelectionPoint(text, range.end - 1),
        ),
      );
    });
  }

  void _showMessage(String message) {
    if (_disposed) return;
    onMessage(message);
  }

  void _resetClickTracking() {
    _clickTracker.reset();
    _pendingTapSuppression = null;
    _pendingClick = null;
  }

  void _notifyChanged() {
    if (_disposed) return;
    notifyListeners();
  }
}

class _PendingClick {
  _PendingClick({
    required this.pointer,
    required this.downPosition,
    required this.clickCount,
  });

  final int pointer;
  final Offset downPosition;
  final int clickCount;
  bool exceededSlop = false;
}

class _TapSuppression {
  const _TapSuppression(this.position, this.at);

  final Offset position;
  final DateTime at;
}
