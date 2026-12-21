import 'dart:async';
import 'dart:ui' show Offset;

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
class PdfSelectionController {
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
  _TapSuppression? _pendingTapSuppression;
  _PendingClick? _pendingClick;
  int _contextMenuSessionId = 0;
  bool _disposed = false;

  /// Identifica uma nova abertura do menu de contexto; usado para fixar a
  /// posição do menu na tela sem que ele acompanhe o documento ao rolar.
  int get contextMenuSessionId => _contextMenuSessionId;

  void dispose() {
    _disposed = true;
    _clickTracker.reset();
    _contextMenuPointers.clear();
    _pendingTapSuppression = null;
    _pendingClick = null;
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
    final startedOnContextMenu = _contextMenuPointers.remove(event.pointer);
    if ((event.buttons & kSecondaryButton) != 0 &&
        !startedOnContextMenu &&
        engine.isSelection) {
      _contextMenuSessionId++;
    }
    if ((event.buttons & kPrimaryButton) == 0 || !engine.isSelection) {
      _resetClickTracking();
      return;
    }
    if (startedOnContextMenu) {
      _pendingClick = null;
      return;
    }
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

  /// Limpa a seleção no fim de um clique simples, sem esperar o timeout do
  /// duplo clique do `GestureDetector` do pdfrx (~300 ms).
  void handlePointerUp(PointerUpEvent event) {
    if (_disposed) return;
    _contextMenuPointers.remove(event.pointer);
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
    unawaited(delegate.clearTextSelection());
  }

  void handlePointerCancel(PointerCancelEvent event) {
    if (_disposed) return;
    _contextMenuPointers.remove(event.pointer);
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
      _resetClickTracking();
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
    unawaited(
      controller.textSelectionDelegate.selectWord(details.documentPosition),
    );
    return true;
  }

  void selectAll() {
    final controller = engine.pdfViewerController;
    if (!controller.isReady) return;
    unawaited(controller.textSelectionDelegate.selectAllText());
  }

  /// Limpa a seleção atual; retorna `true` quando havia algo selecionado.
  bool clearSelection() {
    final controller = engine.pdfViewerController;
    if (!controller.isReady) return false;
    final delegate = controller.textSelectionDelegate;
    if (!delegate.hasSelectedText) return false;
    unawaited(delegate.clearTextSelection());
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
