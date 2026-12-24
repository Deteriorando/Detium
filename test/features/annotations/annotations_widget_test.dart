import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:detium/app/app.dart';
import 'package:detium/features/annotations/data/in_memory_annotations_repository.dart';
import 'package:detium/features/annotations/domain/annotation.dart';
import 'package:detium/features/annotations/domain/annotations_controller.dart';
import 'package:detium/features/annotations/presentation/widgets/annotation_card.dart';
import 'package:detium/features/annotations/presentation/widgets/annotation_name_dialog.dart';
import 'package:detium/features/annotations/presentation/widgets/annotations_panel.dart';
import 'package:detium/features/markings/domain/marking.dart';
import 'package:detium/features/history/data/in_memory_history_repository.dart';
import 'package:detium/features/history/domain/reading_history.dart';
import 'package:detium/features/viewer/domain/pdf_selection.dart';
import 'package:detium/features/viewer/presentation/viewer_page.dart';

void main() {
  test('formatAnnotationCreatedAt usa data e hora fixas', () {
    expect(
      formatAnnotationCreatedAt(DateTime(2026, 1, 5, 9, 7)),
      '05/01/2026 09:07',
    );
  });

  testWidgets(
    'AnnotationCard mostra nome, página, horário e responde ao toque',
    (tester) async {
      final annotation = Annotation(
        id: 'a1',
        documentPath: '/livros/estudo.pdf',
        documentName: 'estudo.pdf',
        name: 'Definição de entropia',
        description: 'Resumo do capítulo 3.',
        color: MarkingColor.blue,
        text: 'A entropia mede a desordem.',
        page: 12,
        createdAt: DateTime(2026, 12, 19, 14, 30),
      );
      var tapped = 0;
      var removed = 0;
      var edited = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AnnotationCard(
              annotation: annotation,
              onTap: () => tapped++,
              onRemove: () => removed++,
              onEdit: () => edited++,
            ),
          ),
        ),
      );

      expect(find.text('Definição de entropia'), findsOneWidget);
      expect(find.text('Resumo do capítulo 3.'), findsOneWidget);
      expect(find.text('A entropia mede a desordem.'), findsOneWidget);
      expect(find.text('Página 12'), findsOneWidget);
      expect(find.text('19/12/2026 14:30'), findsOneWidget);
      expect(find.byTooltip('Remover anotação'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('edit-annotation-a1')));
      expect(edited, 1);
      expect(tapped, 0);

      await tester.tap(find.byKey(const ValueKey('remove-annotation-a1')));
      expect(removed, 1);
      expect(tapped, 0);

      await tester.tap(find.byType(AnnotationCard));
      expect(tapped, 1);
    },
  );

  testWidgets('AnnotationsPanel lista apenas o documento e abre a anotação', (
    tester,
  ) async {
    final controller = AnnotationsController(
      repository: InMemoryAnnotationsRepository(),
    );
    addTearDown(controller.dispose);
    await controller.load();
    final visible = await controller.add(
      documentPath: '/doc/a.pdf',
      documentName: 'a.pdf',
      name: 'Nota do documento A',
      text: 'Trecho A',
      page: 4,
    );
    await controller.add(
      documentPath: '/doc/b.pdf',
      documentName: 'b.pdf',
      name: 'Nota do documento B',
      text: 'Trecho B',
      page: 9,
    );

    Annotation? opened;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnnotationsPanel(
            controller: controller,
            documentPath: '/doc/a.pdf',
            onOpenAnnotation: (annotation) => opened = annotation,
          ),
        ),
      ),
    );

    expect(find.text('Anotações'), findsOneWidget);
    expect(find.text('Nota do documento A'), findsOneWidget);
    expect(find.text('Nota do documento B'), findsNothing);
    expect(find.text('Página 4'), findsOneWidget);

    await tester.tap(find.byKey(ValueKey('annotation-card-${visible.id}')));
    expect(opened, visible);
  });

  testWidgets('AnnotationsPanel remove a anotação pelo botão do card', (
    tester,
  ) async {
    final repository = InMemoryAnnotationsRepository();
    final controller = AnnotationsController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();
    final visible = await controller.add(
      documentPath: '/doc/a.pdf',
      documentName: 'a.pdf',
      name: 'Nota removível',
      text: 'Trecho A',
      page: 4,
    );

    var opened = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnnotationsPanel(
            controller: controller,
            documentPath: '/doc/a.pdf',
            onOpenAnnotation: (_) => opened++,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(ValueKey('remove-annotation-${visible.id}')));
    await tester.pumpAndSettle();
    await controller.flush();

    expect(opened, 0);
    expect(find.text('Nota removível'), findsNothing);
    expect(find.text('Nenhuma anotação neste documento.'), findsOneWidget);
    expect(controller.annotations, isEmpty);
    expect(await repository.loadAll(), isEmpty);
  });

  testWidgets('AnnotationsPanel delega a remoção ao callback do app', (
    tester,
  ) async {
    final controller = AnnotationsController(
      repository: InMemoryAnnotationsRepository(),
    );
    addTearDown(controller.dispose);
    await controller.load();
    final annotation = await controller.add(
      documentPath: '/doc/a.pdf',
      documentName: 'a.pdf',
      name: 'Nota vinculada',
      text: 'Trecho',
      page: 2,
    );
    Annotation? removed;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnnotationsPanel(
            controller: controller,
            documentPath: '/doc/a.pdf',
            onOpenAnnotation: (_) {},
            onRemove: (item) async => removed = item,
          ),
        ),
      ),
    );

    await tester.tap(
      find.byKey(ValueKey('remove-annotation-${annotation.id}')),
    );
    await tester.pump();

    expect(removed, annotation);
    expect(controller.annotations, hasLength(1));
  });

  testWidgets('AnnotationsPanel mostra estados vazios', (tester) async {
    final controller = AnnotationsController(
      repository: InMemoryAnnotationsRepository(),
    );
    addTearDown(controller.dispose);
    await controller.load();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnnotationsPanel(
            controller: controller,
            documentPath: '/doc/a.pdf',
            onOpenAnnotation: (_) {},
          ),
        ),
      ),
    );
    expect(find.text('Nenhuma anotação neste documento.'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnnotationsPanel(
            controller: controller,
            documentPath: null,
            onOpenAnnotation: (_) {},
          ),
        ),
      ),
    );
    expect(find.text('Nenhum documento aberto.'), findsOneWidget);
  });

  testWidgets('AnnotationNameDialog valida título e devolve descrição e cor', (
    tester,
  ) async {
    AnnotationDraft? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showDialog<AnnotationDraft>(
                  context: context,
                  builder: (_) => const AnnotationNameDialog(
                    selectedText: 'Texto selecionado no PDF',
                    pageNumber: 3,
                  ),
                );
              },
              child: const Text('Abrir diálogo'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir diálogo'));
    await tester.pumpAndSettle();
    expect(find.text('Nova anotação'), findsOneWidget);
    expect(find.text('Trecho selecionado — página 3'), findsOneWidget);
    expect(find.text('Texto selecionado no PDF'), findsOneWidget);

    await tester.tap(find.text('Salvar'));
    await tester.pump();
    expect(find.text('Informe um título para a anotação.'), findsOneWidget);
    expect(result, isNull);

    await tester.enterText(
      find.byKey(const ValueKey('annotation-name-field')),
      '  Ideia principal  ',
    );
    await tester.enterText(
      find.byKey(const ValueKey('annotation-description-field')),
      '  Minha observação  ',
    );
    await tester.tap(find.byKey(const ValueKey('annotation-color-blue')));
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.name, 'Ideia principal');
    expect(result!.description, 'Minha observação');
    expect(result!.color, MarkingColor.blue);
    expect(find.byType(AnnotationNameDialog), findsNothing);
  });

  testWidgets('AnnotationsPanel edita título, descrição e cor da anotação', (
    tester,
  ) async {
    final repository = InMemoryAnnotationsRepository();
    final controller = AnnotationsController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();
    final annotation = await controller.add(
      documentPath: '/doc/a.pdf',
      documentName: 'a.pdf',
      name: 'Título antigo',
      description: 'Descrição antiga',
      color: MarkingColor.yellow,
      text: 'Trecho selecionado',
      page: 4,
    );
    var opened = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnnotationsPanel(
            controller: controller,
            documentPath: '/doc/a.pdf',
            onOpenAnnotation: (_) => opened++,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(ValueKey('edit-annotation-${annotation.id}')));
    await tester.pumpAndSettle();
    expect(find.text('Editar anotação'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('annotation-name-field')),
      'Título novo',
    );
    await tester.enterText(
      find.byKey(const ValueKey('annotation-description-field')),
      'Descrição nova',
    );
    await tester.tap(find.byKey(const ValueKey('annotation-color-pink')));
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    await controller.flush();

    final updated = controller.annotations.single;
    expect(updated.id, annotation.id);
    expect(updated.name, 'Título novo');
    expect(updated.description, 'Descrição nova');
    expect(updated.color, MarkingColor.pink);
    expect(find.text('Título novo'), findsOneWidget);
    expect(find.text('Descrição nova'), findsOneWidget);
    expect(await repository.loadAll(), [updated]);
    expect(opened, 0);
  });

  testWidgets('Lápis na AppBar ativa/desativa o painel abaixo dela', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PdfViewerPage(
          initialSelection: const PdfSelectionSuccess(
            name: 'livro.pdf',
            path: '/caminho/que/nao/existe.pdf',
          ),
          annotationsPanelBuilder: (context, documentPath, onGoToPage) {
            return Container(
              key: const ValueKey('painel-de-teste'),
              alignment: Alignment.center,
              child: TextButton(
                key: const ValueKey('ir-para-pagina'),
                onPressed: () => onGoToPage(5),
                child: const Text('Ir para página 5'),
              ),
            );
          },
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();

    expect(find.byTooltip('Anotações'), findsOneWidget);
    expect(find.byKey(const ValueKey('toggle-annotations')), findsOneWidget);
    expect(find.byKey(const ValueKey('painel-de-teste')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('toggle-annotations')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('painel-de-teste')), findsOneWidget);

    final appBarBottom = tester.getBottomLeft(find.byType(AppBar)).dy;
    final panelTop = tester
        .getTopLeft(find.byKey(const ValueKey('painel-de-teste')))
        .dy;
    expect(panelTop, greaterThanOrEqualTo(appBarBottom));

    await tester.tap(find.byKey(const ValueKey('toggle-annotations')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('painel-de-teste')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('toggle-annotations')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ir-para-pagina')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('painel-de-teste')), findsNothing);
  });

  testWidgets('DetiumApp injeta o painel de anotações no leitor', (
    tester,
  ) async {
    final history = ReadingHistory(
      repository: InMemoryReadingHistoryRepository(),
    );
    final annotations = AnnotationsController(
      repository: InMemoryAnnotationsRepository(),
    );
    addTearDown(history.dispose);
    addTearDown(annotations.dispose);
    await annotations.load();

    await tester.pumpWidget(
      DetiumApp(
        history: history,
        annotations: annotations,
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

    await tester.tap(find.byKey(const ValueKey('toggle-annotations')));
    await tester.pumpAndSettle();

    expect(find.byType(AnnotationsPanel), findsOneWidget);
    expect(find.text('Anotações'), findsOneWidget);
    expect(find.text('Nenhum documento aberto.'), findsOneWidget);
  });
}
