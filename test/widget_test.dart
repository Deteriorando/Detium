import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:detium/app/app.dart';
import 'package:detium/features/history/data/in_memory_history_repository.dart';
import 'package:detium/features/history/domain/reading_history.dart';
import 'package:detium/features/viewer/domain/pdf_engine.dart';
import 'package:detium/features/viewer/domain/pdf_selection.dart';
import 'package:detium/features/viewer/domain/pdf_tool.dart';
import 'package:detium/features/viewer/presentation/pdf_engine_provider.dart';
import 'package:detium/features/viewer/presentation/viewer_page.dart';
import 'package:detium/features/viewer/presentation/widgets/floating_toolbar.dart';
import 'package:detium/features/viewer/presentation/widgets/page_jump_card.dart';

void main() {
  testWidgets('Abre na Home com o histórico vazio', (
    WidgetTester tester,
  ) async {
    final history = ReadingHistory(
      repository: InMemoryReadingHistoryRepository(),
    );
    addTearDown(history.dispose);

    await tester.pumpWidget(DetiumApp(history: history));
    await tester.pumpAndSettle();

    expect(find.text('Detium'), findsOneWidget);
    expect(find.text('Abrir PDF'), findsOneWidget);
    expect(find.text('Nenhum PDF recente ainda.'), findsOneWidget);
    expect(find.text('Selecionar arquivo PDF'), findsNothing);
  });

  testWidgets('Não entra no leitor quando a seleção falha', (
    WidgetTester tester,
  ) async {
    final history = ReadingHistory(
      repository: InMemoryReadingHistoryRepository(),
    );
    addTearDown(history.dispose);

    await tester.pumpWidget(
      DetiumApp(
        history: history,
        pickPdf: () async =>
            const PdfSelectionFailure('O arquivo PDF está vazio.'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Abrir PDF'));
    await tester.pumpAndSettle();

    expect(find.byType(PdfViewerPage), findsNothing);
    expect(find.text('Abrir PDF'), findsOneWidget);
    expect(find.text('O arquivo PDF está vazio.'), findsOneWidget);
  });

  testWidgets('Não entra no leitor quando o usuário cancela a seleção', (
    WidgetTester tester,
  ) async {
    final history = ReadingHistory(
      repository: InMemoryReadingHistoryRepository(),
    );
    addTearDown(history.dispose);

    await tester.pumpWidget(
      DetiumApp(
        history: history,
        pickPdf: () async => const PdfSelectionCancelled(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Abrir PDF'));
    await tester.pumpAndSettle();

    expect(find.byType(PdfViewerPage), findsNothing);
    expect(find.text('Abrir PDF'), findsOneWidget);
    expect(find.text('Aguardando seleção de arquivo…'), findsNothing);
  });

  testWidgets('Entra no leitor depois que o seletor devolve PDF validado', (
    WidgetTester tester,
  ) async {
    final history = ReadingHistory(
      repository: InMemoryReadingHistoryRepository(),
    );
    addTearDown(history.dispose);

    await tester.pumpWidget(
      DetiumApp(
        history: history,
        pickPdf: () async => const PdfSelectionSuccess(
          name: 'livro.pdf',
          path: '/caminho/que/nao/existe.pdf',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Abrir PDF'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();

    expect(find.byType(PdfViewerPage), findsOneWidget);
    expect(find.text('Abrir PDF'), findsNothing);
    expect(find.byTooltip('Abrir PDF'), findsNothing);
    expect(find.byTooltip('Fechar PDF'), findsNothing);
  });

  testWidgets('Barra flutuante aciona a marcação livre', (
    WidgetTester tester,
  ) async {
    final engine = PdfEngine();
    addTearDown(engine.dispose);
    var marks = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PdfEngineProvider(
            engine: engine,
            child: FloatingToolbar(onMarkSelection: () => marks++),
          ),
        ),
      ),
    );

    expect(find.byTooltip('Marcar seleção'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('create-free-marking')));
    await tester.pump();

    expect(marks, 1);
  });

  testWidgets('Botão de marcar pulsa visualmente ao ser clicado', (
    WidgetTester tester,
  ) async {
    final engine = PdfEngine();
    addTearDown(engine.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PdfEngineProvider(
            engine: engine,
            child: FloatingToolbar(onMarkSelection: () {}),
          ),
        ),
      ),
    );

    final markButton = find.byKey(const ValueKey('create-free-marking'));
    final transform = find.descendant(
      of: markButton,
      matching: find.byKey(const ValueKey('toolbar-button-pulse')),
    );
    expect(
      tester.widget<Transform>(transform).transform.getMaxScaleOnAxis(),
      closeTo(1.0, 0.001),
    );

    await tester.tap(markButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(
      tester.widget<Transform>(transform).transform.getMaxScaleOnAxis(),
      greaterThan(1.0),
    );

    await tester.pumpAndSettle();
    expect(
      tester.widget<Transform>(transform).transform.getMaxScaleOnAxis(),
      closeTo(1.0, 0.001),
    );
  });

  testWidgets('Indicador de página abre card e valida a página escolhida', (
    WidgetTester tester,
  ) async {
    final engine = PdfEngine();
    addTearDown(engine.dispose);
    late Directory dir;
    late bool loaded;
    await tester.runAsync(() async {
      dir = await Directory.systemTemp.createTemp('detium-page-jump');
      final file = File('${dir.path}/livro.pdf');
      await file.writeAsBytes([1, 2, 3]);
      loaded = await engine.loadSelection(
        PdfSelectionSuccess(name: 'livro.pdf', path: file.path),
      );
    });
    addTearDown(() {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });
    expect(loaded, isTrue);
    engine.onDocumentLoaded(10);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PdfEngineProvider(
            engine: engine,
            child: const FloatingToolbar(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('1 / 10'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('page-label')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(PageJumpCard), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('page-jump-field')),
      '99',
    );
    await tester.tap(find.byKey(const ValueKey('page-jump-confirm')));
    await tester.pump();
    expect(find.text('Escolha uma página entre 1 e 10.'), findsOneWidget);
    expect(find.byType(PageJumpCard), findsOneWidget);
    expect(engine.pageNumber, 1);

    await tester.enterText(
      find.byKey(const ValueKey('page-jump-field')),
      '4',
    );
    await tester.tap(find.byKey(const ValueKey('page-jump-confirm')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(PageJumpCard), findsNothing);
    expect(engine.pageNumber, 4);
    expect(find.text('4 / 10'), findsOneWidget);
  });

  testWidgets('Barra flutuante reflete o estado da engine', (
    WidgetTester tester,
  ) async {
    final engine = PdfEngine();
    addTearDown(engine.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PdfEngineProvider(
            engine: engine,
            child: const FloatingToolbar(),
          ),
        ),
      ),
    );

    expect(find.text('100%'), findsOneWidget);
    expect(find.text('– / –'), findsOneWidget);
    expect(find.byIcon(Icons.pan_tool_outlined), findsOneWidget);
    expect(find.byIcon(Icons.text_fields), findsOneWidget);

    await tester.tap(find.byIcon(Icons.text_fields));
    await tester.pump();

    expect(engine.tool, PdfTool.selection);
    expect(engine.isSelection, isTrue);
  });
}
