import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import 'package:detium/features/viewer/domain/pdf_engine.dart';
import 'package:detium/features/viewer/domain/pdf_tool.dart';
import 'package:detium/features/viewer/presentation/selection/pdf_selection_controller.dart';
import 'package:detium/features/viewer/presentation/selection/pdf_selection_menu.dart';
import 'package:detium/features/viewer/presentation/input/pdf_viewer_key_handler.dart';

class _FakeSelectionDelegate implements PdfTextSelectionDelegate {
  bool selected = true;
  int clears = 0;

  @override
  bool get isTextSelectionEnabled => true;

  @override
  bool get isCopyAllowed => true;

  @override
  bool get isSelectingAllText => false;

  @override
  bool get hasSelectedText => selected;

  @override
  Future<void> clearTextSelection() {
    clears++;
    selected = false;
    return Future<void>.value();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeViewerController extends PdfViewerController {
  _FakeViewerController(this.delegate);

  final _FakeSelectionDelegate delegate;

  @override
  bool get isReady => true;

  @override
  PdfTextSelectionDelegate get textSelectionDelegate => delegate;

  @override
  Offset? globalToDocument(Offset global) => null;

  @override
  FutureOr<T?> useDocument<T>(
    FutureOr<T> Function(PdfDocument document) task, {
    bool ensureLoaded = true,
    Completer? cancelLoading,
  }) => null;
}

class _FakeSelectionEngine extends PdfEngine {
  _FakeSelectionEngine(this._controller);

  final PdfViewerController _controller;

  @override
  PdfViewerController get pdfViewerController => _controller;
}

PointerDownEvent _down(
  int pointer,
  Offset position, {
  Duration timeStamp = Duration.zero,
}) {
  return PointerDownEvent(
    pointer: pointer,
    position: position,
    buttons: kPrimaryButton,
    kind: PointerDeviceKind.mouse,
    timeStamp: timeStamp,
  );
}

PointerMoveEvent _move(int pointer, Offset position) {
  return PointerMoveEvent(
    pointer: pointer,
    position: position,
    kind: PointerDeviceKind.mouse,
  );
}

PointerUpEvent _up(int pointer, Offset position) {
  return PointerUpEvent(
    pointer: pointer,
    position: position,
    kind: PointerDeviceKind.mouse,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late PdfEngine engine;

  setUp(() => engine = PdfEngine());
  tearDown(() => engine.dispose());

  test('ações de seleção são seguras sem documento aberto', () async {
    final messages = <String>[];
    final controller = PdfSelectionController(
      engine: engine,
      onMessage: messages.add,
    );

    expect(controller.clearSelection(), isFalse);
    await controller.copySelection();
    expect(await controller.selectedText(), isNull);
    expect(await controller.selectedMarkup(), isNull);
    controller.selectAll();

    controller.handlePointerDown(
      PointerDownEvent(
        pointer: 1,
        position: Offset.zero,
        buttons: kPrimaryButton,
      ),
    );

    final details = PdfViewerGeneralTapHandlerDetails(
      localPosition: Offset.zero,
      documentPosition: Offset.zero,
      type: PdfViewerGeneralTapType.tap,
      tapOn: PdfViewerPart.background,
    );
    expect(
      controller.handleGeneralTap(engine.pdfViewerController, details),
      isFalse,
    );
    expect(messages, isEmpty);

    controller.dispose();
    await controller.copySelection();
  });

  test('clique simples limpa a seleção já no pointer up', () {
    final delegate = _FakeSelectionDelegate();
    final fakeEngine = _FakeSelectionEngine(_FakeViewerController(delegate));
    fakeEngine.setTool(PdfTool.selection);
    addTearDown(fakeEngine.dispose);
    final controller = PdfSelectionController(
      engine: fakeEngine,
      onMessage: (_) {},
    );
    addTearDown(controller.dispose);

    controller.handlePointerDown(_down(1, const Offset(20, 30)));
    expect(delegate.clears, 0);
    controller.handlePointerUp(_up(1, const Offset(20, 30)));

    expect(delegate.clears, 1);
    expect(delegate.selected, isFalse);
  });

  test('arrastar para selecionar não limpa a seleção no pointer up', () {
    final delegate = _FakeSelectionDelegate();
    final fakeEngine = _FakeSelectionEngine(_FakeViewerController(delegate));
    fakeEngine.setTool(PdfTool.selection);
    addTearDown(fakeEngine.dispose);
    final controller = PdfSelectionController(
      engine: fakeEngine,
      onMessage: (_) {},
    );
    addTearDown(controller.dispose);

    controller.handlePointerDown(_down(1, const Offset(20, 30)));
    controller.handlePointerMove(_move(1, const Offset(80, 30)));
    controller.handlePointerUp(_up(1, const Offset(80, 30)));
    expect(delegate.clears, 0);

    // Depois do arrasto a contagem de cliques recomeça: o próximo clique
    // simples limpa normalmente.
    controller.handlePointerDown(_down(2, const Offset(90, 90)));
    controller.handlePointerUp(_up(2, const Offset(90, 90)));
    expect(delegate.clears, 1);
  });

  test('duplo clique não limpa a palavra selecionada no pointer up', () {
    final delegate = _FakeSelectionDelegate()..selected = false;
    final fakeEngine = _FakeSelectionEngine(_FakeViewerController(delegate));
    fakeEngine.setTool(PdfTool.selection);
    addTearDown(fakeEngine.dispose);
    final controller = PdfSelectionController(
      engine: fakeEngine,
      onMessage: (_) {},
    );
    addTearDown(controller.dispose);

    controller.handlePointerDown(_down(1, const Offset(20, 30)));
    controller.handlePointerUp(_up(1, const Offset(20, 30)));
    expect(delegate.clears, 0);

    delegate.selected = true;
    controller.handlePointerDown(
      _down(
        2,
        const Offset(20, 30),
        timeStamp: const Duration(milliseconds: 100),
      ),
    );
    controller.handlePointerUp(_up(2, const Offset(20, 30)));
    expect(delegate.clears, 0);
    expect(delegate.selected, isTrue);
  });

  test('alças nativas só são usadas quando o último ponteiro é toque', () {
    final delegate = _FakeSelectionDelegate();
    final fakeEngine = _FakeSelectionEngine(_FakeViewerController(delegate));
    fakeEngine.setTool(PdfTool.selection);
    addTearDown(fakeEngine.dispose);
    final controller = PdfSelectionController(
      engine: fakeEngine,
      onMessage: (_) {},
    );
    addTearDown(controller.dispose);

    expect(controller.usesNativeTouchSelectionHandles, isFalse);

    controller.handlePointerDown(
      const PointerDownEvent(
        pointer: 1,
        position: Offset(20, 30),
        buttons: kPrimaryButton,
        kind: PointerDeviceKind.mouse,
      ),
    );
    controller.handlePointerUp(_up(1, const Offset(20, 30)));
    expect(controller.usesNativeTouchSelectionHandles, isFalse);

    delegate.selected = true;
    controller.handlePointerDown(
      const PointerDownEvent(
        pointer: 2,
        position: Offset(20, 30),
        buttons: kPrimaryButton,
        kind: PointerDeviceKind.touch,
      ),
    );
    expect(controller.usesNativeTouchSelectionHandles, isTrue);
    controller.handlePointerUp(_up(2, const Offset(20, 30)));

    controller.handlePointerDown(
      const PointerDownEvent(
        pointer: 3,
        position: Offset(20, 30),
        buttons: kPrimaryButton,
        kind: PointerDeviceKind.stylus,
      ),
    );
    expect(controller.usesNativeTouchSelectionHandles, isFalse);
    controller.handlePointerUp(_up(3, const Offset(20, 30)));
  });

  test('arraste da alça própria marca seleção ativa e encerra o estado', () {
    final delegate = _FakeSelectionDelegate();
    final fakeEngine = _FakeSelectionEngine(_FakeViewerController(delegate));
    fakeEngine.setTool(PdfTool.selection);
    addTearDown(fakeEngine.dispose);
    final controller = PdfSelectionController(
      engine: fakeEngine,
      onMessage: (_) {},
    );
    addTearDown(controller.dispose);

    const pageText = PdfPageText(
      pageNumber: 1,
      fullText: 'A',
      charRects: [],
      fragments: [],
    );
    const anchor = PdfTextSelectionAnchor(
      Rect.fromLTWH(10, 20, 8, 10),
      PdfTextDirection.ltr,
      PdfTextSelectionAnchorType.a,
      pageText,
      0,
    );

    controller.beginSelectionHandleDrag(anchor, const Offset(15, 25));
    expect(controller.isHandlePanning, isTrue);
    expect(controller.isSelecting, isTrue);
    expect(controller.shouldShowContextMenu, isFalse);

    controller.updateSelectionHandleDrag(const Offset(40, 50));
    expect(controller.isHandlePanning, isTrue);
    expect(controller.isSelecting, isTrue);

    controller.endSelectionHandleDrag();
    expect(controller.isHandlePanning, isFalse);
    expect(controller.isSelecting, isFalse);
  });

  test('clique no menu de contexto não limpa a seleção', () {
    final delegate = _FakeSelectionDelegate();
    final fakeEngine = _FakeSelectionEngine(_FakeViewerController(delegate));
    fakeEngine.setTool(PdfTool.selection);
    addTearDown(fakeEngine.dispose);
    final controller = PdfSelectionController(
      engine: fakeEngine,
      onMessage: (_) {},
    );
    addTearDown(controller.dispose);

    controller.notePointerOnContextMenu(7);
    controller.handlePointerDown(_down(7, const Offset(20, 30)));
    controller.handlePointerUp(_up(7, const Offset(20, 30)));
    expect(delegate.clears, 0);

    controller.handlePointerDown(_down(8, const Offset(200, 200)));
    controller.handlePointerUp(_up(8, const Offset(200, 200)));
    expect(delegate.clears, 1);
  });

  test('cancelamento e long press não limpam a seleção no pointer up', () {
    final delegate = _FakeSelectionDelegate();
    final fakeEngine = _FakeSelectionEngine(_FakeViewerController(delegate));
    fakeEngine.setTool(PdfTool.selection);
    addTearDown(fakeEngine.dispose);
    final controller = PdfSelectionController(
      engine: fakeEngine,
      onMessage: (_) {},
    );
    addTearDown(controller.dispose);

    controller.handlePointerDown(_down(1, const Offset(20, 30)));
    controller.handlePointerCancel(
      PointerCancelEvent(pointer: 1, position: const Offset(20, 30)),
    );
    controller.handlePointerUp(_up(1, const Offset(20, 30)));
    expect(delegate.clears, 0);

    controller.handlePointerDown(_down(2, const Offset(40, 50)));
    controller.handleGeneralTap(
      fakeEngine.pdfViewerController,
      const PdfViewerGeneralTapHandlerDetails(
        localPosition: Offset(40, 50),
        documentPosition: Offset(40, 50),
        type: PdfViewerGeneralTapType.longPress,
        tapOn: PdfViewerPart.background,
      ),
    );
    controller.handlePointerUp(_up(2, const Offset(40, 50)));
    expect(delegate.clears, 0);
    expect(delegate.selected, isTrue);
  });

  test('botão direito abre nova sessão de menu de contexto', () {
    final delegate = _FakeSelectionDelegate();
    final fakeEngine = _FakeSelectionEngine(_FakeViewerController(delegate));
    fakeEngine.setTool(PdfTool.selection);
    addTearDown(fakeEngine.dispose);
    final controller = PdfSelectionController(
      engine: fakeEngine,
      onMessage: (_) {},
    );
    addTearDown(controller.dispose);

    expect(controller.contextMenuSessionId, 0);
    controller.handlePointerDown(
      const PointerDownEvent(
        pointer: 1,
        position: Offset(20, 30),
        buttons: kSecondaryButton,
        kind: PointerDeviceKind.mouse,
      ),
    );
    expect(controller.contextMenuSessionId, 1);

    // Botão direito sobre o próprio menu não inicia outra sessão.
    controller.notePointerOnContextMenu(2);
    controller.handlePointerDown(
      const PointerDownEvent(
        pointer: 2,
        position: Offset(30, 40),
        buttons: kSecondaryButton,
        kind: PointerDeviceKind.mouse,
      ),
    );
    expect(controller.contextMenuSessionId, 1);
  });

  testWidgets(
    'menu de contexto mantém Align na raiz e deixa cliques fora ao visualizador',
    (tester) async {
      final delegate = _FakeSelectionDelegate();
      final menuPointers = <int>[];
      final outsidePointers = <int>[];
      var copies = 0;
      Widget? builtMenu;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                Positioned.fill(
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (event) =>
                        outsidePointers.add(event.pointer),
                    child: const ColoredBox(color: Colors.white),
                  ),
                ),
                Builder(
                  builder: (context) {
                    builtMenu = buildPdfSelectionContextMenu(
                      context,
                      PdfViewerContextMenuBuilderParams(
                        isTextSelectionEnabled: true,
                        anchorA: const Offset(160, 120),
                        textSelectionDelegate: delegate,
                        dismissContextMenu: () {},
                        contextMenuFor: PdfViewerPart.selectedText,
                      ),
                      onCopy: () => copies++,
                      onSelectAll: () {},
                      onAnnotate: () {},
                      onMark: () {},
                      onPointerDown: menuPointers.add,
                    );
                    return builtMenu ?? const SizedBox.shrink();
                  },
                ),
              ],
            ),
          ),
        ),
      );

      expect(builtMenu, isA<Align>());
      expect(
        find.byKey(const ValueKey('selection-context-menu')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('selection-context-menu-divider')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('selection-context-menu-Copiar')),
        findsOneWidget,
      );

      await tester.tapAt(const Offset(700, 500));
      expect(outsidePointers, isNotEmpty);
      expect(menuPointers, isEmpty);

      outsidePointers.clear();
      await tester.tap(find.text('Copiar'));
      expect(menuPointers, isNotEmpty);
      expect(outsidePointers, isEmpty);
      expect(copies, 1);
    },
  );

  testWidgets(
    'menu ignora arrasto e rolagem e só fecha com clique fora ou nova sessão',
    (tester) async {
      final delegate = _FakeSelectionDelegate();
      var anchor = const Offset(220, 180);
      var sessionId = 1;
      var dismissals = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                const Positioned.fill(child: ColoredBox(color: Colors.white)),
                StatefulBuilder(
                  builder: (context, setState) {
                    return buildPdfSelectionContextMenu(
                          context,
                          PdfViewerContextMenuBuilderParams(
                            isTextSelectionEnabled: true,
                            anchorA: anchor,
                            textSelectionDelegate: delegate,
                            dismissContextMenu: () => dismissals++,
                            contextMenuFor: PdfViewerPart.selectedText,
                          ),
                          onCopy: () {},
                          onSelectAll: () {},
                          onAnnotate: () {},
                          onMark: () {},
                          sessionId: sessionId,
                        ) ??
                        const SizedBox.shrink();
                  },
                ),
              ],
            ),
          ),
        ),
      );

      final card = find.byKey(const ValueKey('selection-context-menu'));
      final initialPosition = tester.getTopLeft(card);

      // Mesma sessão: mudar o anchor (como ao rolar o PDF) não move o menu.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                const Positioned.fill(child: ColoredBox(color: Colors.white)),
                StatefulBuilder(
                  builder: (context, setState) {
                    return buildPdfSelectionContextMenu(
                          context,
                          PdfViewerContextMenuBuilderParams(
                            isTextSelectionEnabled: true,
                            anchorA: const Offset(220, 60),
                            textSelectionDelegate: delegate,
                            dismissContextMenu: () => dismissals++,
                            contextMenuFor: PdfViewerPart.selectedText,
                          ),
                          onCopy: () {},
                          onSelectAll: () {},
                          onAnnotate: () {},
                          onMark: () {},
                          sessionId: 1,
                        ) ??
                        const SizedBox.shrink();
                  },
                ),
              ],
            ),
          ),
        ),
      );
      expect(tester.getTopLeft(card), initialPosition);

      // Arrastar fora do menu (rolar/pan) não fecha o menu.
      await tester.dragFrom(const Offset(700, 500), const Offset(0, -120));
      await tester.pump();
      expect(dismissals, 0);
      expect(card, findsOneWidget);

      // Clique simples fora fecha o menu.
      await tester.tapAt(const Offset(700, 500));
      await tester.pump();
      expect(dismissals, 1);

      // Uma nova sessão (novo botão direito) captura o novo anchor.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) =>
                  buildPdfSelectionContextMenu(
                    context,
                    PdfViewerContextMenuBuilderParams(
                      isTextSelectionEnabled: true,
                      anchorA: const Offset(240, 160),
                      textSelectionDelegate: delegate,
                      dismissContextMenu: () {},
                      contextMenuFor: PdfViewerPart.selectedText,
                    ),
                    onCopy: () {},
                    onSelectAll: () {},
                    onAnnotate: () {},
                    onMark: () {},
                    sessionId: 2,
                  ) ??
                  const SizedBox.shrink(),
            ),
          ),
        ),
      );
      expect(tester.getTopLeft(card), const Offset(240, 160));
    },
  );

  testWidgets('menu de contexto pode seguir a posição do PDF na mesma sessão', (
    tester,
  ) async {
    final delegate = _FakeSelectionDelegate();
    var dismissals = 0;

    Widget buildMenu(Offset anchor) {
      return MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              const Positioned.fill(child: ColoredBox(color: Colors.white)),
              Builder(
                builder: (context) =>
                    buildPdfSelectionContextMenu(
                      context,
                      PdfViewerContextMenuBuilderParams(
                        isTextSelectionEnabled: true,
                        anchorA: anchor,
                        textSelectionDelegate: delegate,
                        dismissContextMenu: () => dismissals++,
                        contextMenuFor: PdfViewerPart.selectedText,
                      ),
                      onCopy: () {},
                      onSelectAll: () {},
                      onAnnotate: () {},
                      onMark: () {},
                      sessionId: 1,
                      followPdf: true,
                    ) ??
                    const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
    }

    await tester.pumpWidget(buildMenu(const Offset(220, 180)));
    final card = find.byKey(const ValueKey('selection-context-menu'));
    expect(tester.getTopLeft(card), const Offset(220, 180));

    // Mesma sessão e modo "segue o PDF": a nova posição do documento move o
    // menu.
    await tester.pumpWidget(buildMenu(const Offset(260, 90)));
    expect(tester.getTopLeft(card), const Offset(260, 90));

    // Ao arrastar o PDF para baixo, a âncora pode passar da borda inferior.
    // O menu deve continuar junto do documento, sem grudar no rodapé nem na
    // toolbar.
    await tester.pumpWidget(buildMenu(const Offset(260, 700)));
    expect(tester.getTopLeft(card), const Offset(260, 700));

    // Arrastar fora do menu não fecha o menu.
    await tester.dragFrom(const Offset(700, 500), const Offset(0, -120));
    await tester.pump();
    expect(dismissals, 0);
    expect(card, findsOneWidget);

    // Clique simples fora fecha o menu.
    await tester.tapAt(const Offset(700, 500));
    await tester.pump();
    expect(dismissals, 1);
  });

  testWidgets(
    'menu de contexto avançado mostra somente ícones e guarda ações extras nos três pontinhos',
    (tester) async {
      final delegate = _FakeSelectionDelegate();
      var copies = 0;
      var marks = 0;
      var annotations = 0;
      var selectAlls = 0;
      var dismissals = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) =>
                  buildPdfSelectionContextMenu(
                    context,
                    PdfViewerContextMenuBuilderParams(
                      isTextSelectionEnabled: true,
                      anchorA: const Offset(300, 400),
                      anchorB: const Offset(500, 500),
                      textSelectionDelegate: delegate,
                      dismissContextMenu: () => dismissals++,
                      contextMenuFor: PdfViewerPart.selectedText,
                    ),
                    onCopy: () => copies++,
                    onSelectAll: () => selectAlls++,
                    onAnnotate: () => annotations++,
                    onMark: () => marks++,
                    advanced: true,
                  ) ??
                  const SizedBox.shrink(),
            ),
          ),
        ),
      );

      final menu = find.byKey(const ValueKey('selection-context-menu'));
      expect(menu, findsOneWidget);
      expect(find.text('Copiar'), findsNothing);
      expect(find.text('Marcar'), findsNothing);
      expect(find.text('Selecionar tudo'), findsNothing);
      expect(find.text('Anotar'), findsNothing);
      expect(
        find.byKey(const ValueKey('selection-context-menu-Copiar')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('selection-context-menu-Marcar')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('selection-context-menu-Selecionar tudo')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('selection-context-menu-Mais')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('selection-context-menu-Anotar')),
        findsNothing,
      );
      expect(find.byIcon(Icons.more_horiz_rounded), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('selection-context-menu-Mais')),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey('selection-context-menu-Anotar')),
        findsOneWidget,
      );
      expect(find.text('Anotar'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('selection-context-menu-Anotar')),
      );
      await tester.pump();
      expect(annotations, 1);
      expect(dismissals, 1);

      await tester.tap(
        find.byKey(const ValueKey('selection-context-menu-Copiar')),
      );
      await tester.tap(
        find.byKey(const ValueKey('selection-context-menu-Marcar')),
      );
      await tester.tap(
        find.byKey(const ValueKey('selection-context-menu-Selecionar tudo')),
      );
      await tester.pump();
      expect(copies, 1);
      expect(marks, 1);
      expect(selectAlls, 1);
    },
  );

  for (final advanced in [false, true]) {
    testWidgets(
      'menu de contexto tem só um botão de marcar (avançado: $advanced)',
      (tester) async {
        final delegate = _FakeSelectionDelegate();
        var marks = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) =>
                    buildPdfSelectionContextMenu(
                      context,
                      PdfViewerContextMenuBuilderParams(
                        isTextSelectionEnabled: true,
                        anchorA: const Offset(300, 400),
                        anchorB: const Offset(500, 500),
                        textSelectionDelegate: delegate,
                        dismissContextMenu: () {},
                        contextMenuFor: PdfViewerPart.selectedText,
                      ),
                      onCopy: () {},
                      onSelectAll: () {},
                      onAnnotate: () {},
                      onMark: () => marks++,
                      advanced: advanced,
                    ) ??
                    const SizedBox.shrink(),
              ),
            ),
          ),
        );

        if (advanced) {
          await tester.tap(
            find.byKey(const ValueKey('selection-context-menu-Mais')),
          );
          await tester.pump();
        }

        expect(
          find.byKey(const ValueKey('selection-context-menu-Marcar')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey('selection-context-menu-Marcar')),
        );
        await tester.pump();
        expect(marks, 1);
      },
    );
  }

  testWidgets(
    'menu de contexto avançado fica acima, desce sem espaço e centraliza em seleções grandes',
    (tester) async {
      final delegate = _FakeSelectionDelegate();

      Widget buildMenu(Offset anchorA, Offset? anchorB) {
        return MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) =>
                  buildPdfSelectionContextMenu(
                    context,
                    PdfViewerContextMenuBuilderParams(
                      isTextSelectionEnabled: true,
                      anchorA: anchorA,
                      anchorB: anchorB,
                      textSelectionDelegate: delegate,
                      dismissContextMenu: () {},
                      contextMenuFor: PdfViewerPart.selectedText,
                    ),
                    onCopy: () {},
                    onSelectAll: () {},
                    onAnnotate: () {},
                    onMark: () {},
                    advanced: true,
                  ) ??
                  const SizedBox.shrink(),
            ),
          ),
        );
      }

      final menu = find.byKey(const ValueKey('selection-context-menu'));

      await tester.pumpWidget(
        buildMenu(const Offset(300, 400), const Offset(500, 500)),
      );
      final above = tester.getRect(menu);
      expect(above.bottom, lessThanOrEqualTo(400));
      expect(above.center.dx, closeTo(400, 0.5));

      await tester.pumpWidget(
        buildMenu(const Offset(300, 40), const Offset(500, 80)),
      );
      final below = tester.getRect(menu);
      expect(below.top, greaterThanOrEqualTo(80));
      expect(below.top, closeTo(90, 0.5));

      await tester.pumpWidget(
        buildMenu(const Offset(300, 20), const Offset(500, 580)),
      );
      final centered = tester.getRect(menu);
      expect(centered.center.dy, closeTo(300, 1));
      expect(centered.left, greaterThanOrEqualTo(0));
      expect(centered.right, lessThanOrEqualTo(800));
    },
  );

  testWidgets('menu de contexto aplica o desfoque configurável', (
    tester,
  ) async {
    final delegate = _FakeSelectionDelegate();

    Widget buildMenu(double blur) {
      return MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) =>
                buildPdfSelectionContextMenu(
                  context,
                  PdfViewerContextMenuBuilderParams(
                    isTextSelectionEnabled: true,
                    anchorA: const Offset(160, 120),
                    textSelectionDelegate: delegate,
                    dismissContextMenu: () {},
                    contextMenuFor: PdfViewerPart.selectedText,
                  ),
                  onCopy: () {},
                  onSelectAll: () {},
                  onAnnotate: () {},
                  onMark: () {},
                  blur: blur,
                ) ??
                const SizedBox.shrink(),
          ),
        ),
      );
    }

    final menu = find.byKey(const ValueKey('selection-context-menu'));
    final blurFilter = find.descendant(
      of: menu,
      matching: find.byType(BackdropFilter),
    );

    await tester.pumpWidget(buildMenu(0));
    expect(blurFilter, findsNothing);

    await tester.pumpWidget(buildMenu(9));
    expect(blurFilter, findsOneWidget);
    final clip = tester.widget<ClipRRect>(
      find.descendant(of: menu, matching: find.byType(ClipRRect)),
    );
    expect(clip.borderRadius, BorderRadius.circular(14));
  });

  testWidgets('menu de contexto segue as cores do tema claro e escuro', (
    tester,
  ) async {
    Future<Color?> menuColor(Brightness brightness) async {
      final delegate = _FakeSelectionDelegate();
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.indigo,
              brightness: brightness,
            ),
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) =>
                  buildPdfSelectionContextMenu(
                    context,
                    PdfViewerContextMenuBuilderParams(
                      isTextSelectionEnabled: true,
                      anchorA: const Offset(160, 120),
                      textSelectionDelegate: delegate,
                      dismissContextMenu: () {},
                      contextMenuFor: PdfViewerPart.selectedText,
                    ),
                    onCopy: () {},
                    onSelectAll: () {},
                    onAnnotate: () {},
                    onMark: () {},
                  ) ??
                  const SizedBox.shrink(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return tester
          .widget<Material>(
            find.byKey(const ValueKey('selection-context-menu')),
          )
          .color;
    }

    final light = await menuColor(Brightness.light);
    final dark = await menuColor(Brightness.dark);
    expect(
      light,
      ColorScheme.fromSeed(
        seedColor: Colors.indigo,
        brightness: Brightness.light,
      ).surfaceContainerHigh,
    );
    expect(
      dark,
      ColorScheme.fromSeed(
        seedColor: Colors.indigo,
        brightness: Brightness.dark,
      ).surfaceContainerHigh,
    );
    expect(light, isNot(dark));
  });

  test('atalhos sem modificador e Esc sem seleção não são consumidos', () {
    final controller = PdfSelectionController(
      engine: engine,
      onMessage: (_) {},
    );
    addTearDown(controller.dispose);
    final handler = PdfViewerKeyHandler(engine: engine, selection: controller);

    expect(handler.handleKey(LogicalKeyboardKey.keyC, true), isNull);
    expect(handler.handleKey(LogicalKeyboardKey.keyA, true), isNull);
    expect(handler.handleKey(LogicalKeyboardKey.escape, false), isTrue);
    expect(handler.handleKey(LogicalKeyboardKey.escape, true), isNull);
  });
}
