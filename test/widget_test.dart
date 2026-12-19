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
