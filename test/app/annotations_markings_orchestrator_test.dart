import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import 'package:detium/app/controllers/annotations_markings_orchestrator.dart';
import 'package:detium/features/annotations/data/in_memory_annotations_repository.dart';
import 'package:detium/features/annotations/domain/annotations_controller.dart';
import 'package:detium/features/annotations/presentation/widgets/annotation_name_dialog.dart';
import 'package:detium/features/markings/domain/marking.dart';
import 'package:detium/features/markings/domain/markings_controller.dart';
import 'package:detium/features/settings/domain/settings_controller.dart';
import 'package:detium/features/settings/domain/settings_repository.dart';
import 'package:detium/features/settings/domain/app_settings.dart';
import 'package:detium/features/viewer/domain/selection/selection_markup.dart';

import '../support/memory_markings_repository.dart';

class _MemorySettingsRepository implements SettingsRepository {
  @override
  Future<AppSettings?> load() async => null;

  @override
  Future<void> save(AppSettings settings) async {}

  @override
  Future<void> close() async {}
}

const _selection = SelectionMarkup(
  text: 'Trecho selecionado',
  spans: [
    SelectionSpan(page: 2, rects: [PdfRect(10, 100, 50, 90)]),
  ],
);

Future<
  ({
    AnnotationsController annotations,
    MarkingsController markings,
    AnnotationsMarkingsOrchestrator orchestrator,
  })
>
_createOrchestrator() async {
  final annotations = AnnotationsController(
    repository: InMemoryAnnotationsRepository(),
  );
  final markings = MarkingsController(repository: MemoryMarkingsRepository());
  final settings = SettingsController(repository: _MemorySettingsRepository());
  await annotations.load();
  await markings.load();
  await settings.load();
  final orchestrator = AnnotationsMarkingsOrchestrator(
    annotations: annotations,
    markings: markings,
    settingsController: settings,
    highlightColor: () => MarkingColor.green,
  );
  return (
    annotations: annotations,
    markings: markings,
    orchestrator: orchestrator,
  );
}

void main() {
  testWidgets(
    'anotação cria uma marcação vinculada e a remoção apaga as duas',
    (tester) async {
      final setup = await _createOrchestrator();
      addTearDown(setup.annotations.dispose);
      addTearDown(setup.markings.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  await setup.orchestrator.annotateSelection(
                    context,
                    '/livros/a.pdf',
                    'a.pdf',
                    _selection,
                  );
                },
                child: const Text('Anotar'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Anotar'));
      await tester.pumpAndSettle();
      expect(find.byType(AnnotationNameDialog), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('annotation-name-field')),
        'Minha nota',
      );
      await tester.enterText(
        find.byKey(const ValueKey('annotation-description-field')),
        'Minha descrição',
      );
      await tester.tap(find.byKey(const ValueKey('annotation-color-blue')));
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();

      final annotation = setup.annotations.annotations.single;
      final marking = setup.markings.markings.single;
      expect(annotation.name, 'Minha nota');
      expect(annotation.description, 'Minha descrição');
      expect(annotation.color, MarkingColor.blue);
      expect(marking.mode, MarkingMode.annotation);
      expect(marking.annotationId, annotation.id);
      expect(marking.color, MarkingColor.blue);

      await setup.orchestrator.removeAnnotation(annotation);
      expect(setup.annotations.annotations, isEmpty);
      expect(setup.markings.markings, isEmpty);
    },
  );

  testWidgets('anotação assume o trecho marcado como livre', (tester) async {
    final setup = await _createOrchestrator();
    addTearDown(setup.annotations.dispose);
    addTearDown(setup.markings.dispose);

    // Coberta por inteiro pela seleção.
    await setup.markings.add(
      documentPath: '/livros/a.pdf',
      documentName: 'a.pdf',
      mode: MarkingMode.free,
      text: 'Trecho',
      page: 2,
      spans: const [
        MarkingSpan(
          page: 2,
          rects: [MarkingRect(left: 10, top: 100, right: 30, bottom: 90)],
        ),
      ],
    );
    // Só a metade esquerda está dentro da seleção.
    final partial = await setup.markings.add(
      documentPath: '/livros/a.pdf',
      documentName: 'a.pdf',
      mode: MarkingMode.free,
      text: 'selecionado e mais',
      page: 2,
      spans: const [
        MarkingSpan(
          page: 2,
          rects: [MarkingRect(left: 30, top: 100, right: 70, bottom: 90)],
        ),
      ],
    );

    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) {
              context = ctx;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    final saving = setup.orchestrator.annotateSelection(
      context,
      '/livros/a.pdf',
      'a.pdf',
      _selection,
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('annotation-name-field')),
      'Minha nota',
    );
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    await saving;

    final saved = setup.markings.markings;
    expect(saved, hasLength(2));
    final linked = saved.singleWhere((m) => m.mode == MarkingMode.annotation);
    expect(linked.spans.single.rects, const [
      MarkingRect(left: 10, top: 100, right: 50, bottom: 90),
    ]);
    final rest = saved.singleWhere((m) => m.mode == MarkingMode.free);
    expect(rest.id, partial.id);
    expect(rest.spans.single.rects, const [
      MarkingRect(left: 50, top: 100, right: 70, bottom: 90),
    ]);

    // Desmonta o overlay antes de encerrar o teste, cancelando timers.
    await tester.pumpWidget(const SizedBox());
  });

  test('cor das marcações livres segue a configuração', () async {
    final setup = await _createOrchestrator();
    addTearDown(setup.annotations.dispose);
    addTearDown(setup.markings.dispose);
    final orchestrator = setup.orchestrator;

    for (final mode in MarkingMode.values) {
      await setup.markings.add(
        documentPath: '/livros/a.pdf',
        documentName: 'a.pdf',
        mode: mode,
        annotationId: mode == MarkingMode.annotation ? 'a1' : null,
        text: mode.name,
        page: 2,
        color: MarkingColor.blue,
        spans: const [
          MarkingSpan(
            page: 2,
            rects: [MarkingRect(left: 10, top: 100, right: 50, bottom: 90)],
          ),
        ],
      );
    }
    List<int> painted() => [
      for (final span in orchestrator.buildMarkingOverlay('/livros/a.pdf'))
        span.colorArgb,
    ];

    // Opção desligada: a livre usa a cor padrão (verde neste teste).
    expect(
      painted(),
      unorderedEquals([MarkingColor.green.argb, MarkingColor.blue.argb]),
    );

    var notified = 0;
    orchestrator.markingsAppearance.addListener(() => notified++);
    await orchestrator.settingsController.setViewerChooseColorBeforeMarking(
      true,
    );

    expect(notified, greaterThan(0));
    expect(painted(), [MarkingColor.blue.argb, MarkingColor.blue.argb]);
  });

  testWidgets('remover trecho já marcado não pede cor', (tester) async {
    final setup = await _createOrchestrator();
    addTearDown(setup.annotations.dispose);
    addTearDown(setup.markings.dispose);

    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) {
              context = ctx;
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    var asked = 0;
    Future<void> mark(SelectionMarkup selection) {
      return setup.orchestrator.conventionalMarking(
        context,
        '/livros/a.pdf',
        'a.pdf',
        selection,
        pickColor: () async {
          asked++;
          return MarkingColor.blue;
        },
      );
    }

    const part = SelectionMarkup(
      text: 'Trecho',
      spans: [
        SelectionSpan(page: 2, rects: [PdfRect(10, 100, 30, 90)]),
      ],
    );

    // O mesmo trecho e depois só uma parte dele.
    for (final again in [_selection, part]) {
      asked = 0;
      await mark(_selection);
      expect(asked, 1);
      expect(setup.markings.markings.single.color, MarkingColor.blue);

      await mark(again);
      expect(asked, 1);
      expect(setup.markings.markings, isEmpty);
    }

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('editar anotação atualiza dados e cor da marcação vinculada', (
    tester,
  ) async {
    final setup = await _createOrchestrator();
    addTearDown(setup.annotations.dispose);
    addTearDown(setup.markings.dispose);

    final annotation = await setup.annotations.add(
      documentPath: '/livros/a.pdf',
      documentName: 'a.pdf',
      name: 'Antiga',
      description: 'Descrição antiga',
      color: MarkingColor.yellow,
      text: _selection.text,
      page: _selection.page,
    );
    await setup.markings.add(
      documentPath: '/livros/a.pdf',
      documentName: 'a.pdf',
      mode: MarkingMode.annotation,
      annotationId: annotation.id,
      text: _selection.text,
      page: _selection.page,
      color: MarkingColor.yellow,
      spans: setup.orchestrator.markingCoordinator.toMarkingSpans(_selection),
    );

    await setup.orchestrator.updateAnnotation(
      annotation,
      const AnnotationDraft(
        name: 'Nova',
        description: 'Descrição nova',
        color: MarkingColor.pink,
      ),
    );

    final updated = setup.annotations.annotations.single;
    expect(updated.name, 'Nova');
    expect(updated.description, 'Descrição nova');
    expect(updated.color, MarkingColor.pink);
    expect(setup.markings.markings.single.color, MarkingColor.pink);

    // Título/descrição sem mudar a cor preservam a marcação como está.
    await setup.orchestrator.updateAnnotation(
      updated,
      const AnnotationDraft(
        name: 'Outra',
        description: 'Outra descrição',
        color: MarkingColor.pink,
      ),
    );
    expect(setup.annotations.annotations.single.name, 'Outra');
    expect(setup.markings.markings.single.color, MarkingColor.pink);
  });

  testWidgets('marcação livre alterna ao clicar duas vezes no mesmo trecho', (
    tester,
  ) async {
    final setup = await _createOrchestrator();
    addTearDown(setup.annotations.dispose);
    addTearDown(setup.markings.dispose);

    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) {
              context = ctx;
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    await setup.orchestrator.freeMarking(
      context,
      '/livros/a.pdf',
      'a.pdf',
      _selection,
    );
    expect(setup.markings.markings, hasLength(1));
    expect(setup.markings.markings.single.mode, MarkingMode.free);
    expect(setup.markings.markings.single.color, MarkingColor.green);

    await setup.orchestrator.freeMarking(
      context,
      '/livros/a.pdf',
      'a.pdf',
      _selection,
    );
    expect(setup.markings.markings, isEmpty);

    // Desmonta o overlay antes de encerrar o teste, cancelando timers.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('clique na anotação foca o trecho da marcação vinculada', (
    tester,
  ) async {
    final setup = await _createOrchestrator();
    addTearDown(setup.annotations.dispose);
    addTearDown(setup.markings.dispose);

    final annotation = await setup.annotations.add(
      documentPath: '/livros/a.pdf',
      documentName: 'a.pdf',
      name: 'Nota vinculada',
      text: _selection.text,
      page: _selection.page,
    );
    await setup.markings.add(
      documentPath: '/livros/a.pdf',
      documentName: 'a.pdf',
      mode: MarkingMode.annotation,
      annotationId: annotation.id,
      text: _selection.text,
      page: _selection.page,
      spans: setup.orchestrator.markingCoordinator.toMarkingSpans(_selection),
    );
    final targets = <(int, PdfRect?)>[];
    void onNavigate(int page, [PdfRect? area]) {
      targets.add((page, area));
    }

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => setup.orchestrator.buildAnnotationsPanel(
              context,
              '/livros/a.pdf',
              onNavigate,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ValueKey('annotation-card-${annotation.id}')));
    await tester.pumpAndSettle();

    expect(targets, hasLength(1));
    expect(targets.single.$1, _selection.page);
    final area = targets.single.$2;
    expect(area, isNotNull);
    expect([area!.left, area.top, area.right, area.bottom], [10, 100, 50, 90]);
  });

  testWidgets('anotação sem marcação vinculada vai apenas para a página', (
    tester,
  ) async {
    final setup = await _createOrchestrator();
    addTearDown(setup.annotations.dispose);
    addTearDown(setup.markings.dispose);

    final annotation = await setup.annotations.add(
      documentPath: '/livros/a.pdf',
      documentName: 'a.pdf',
      name: 'Nota antiga',
      text: _selection.text,
      page: 5,
    );
    final targets = <(int, PdfRect?)>[];
    void onNavigate(int page, [PdfRect? area]) {
      targets.add((page, area));
    }

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => setup.orchestrator.buildAnnotationsPanel(
              context,
              '/livros/a.pdf',
              onNavigate,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ValueKey('annotation-card-${annotation.id}')));
    await tester.pumpAndSettle();

    expect(targets, [(5, null)]);
  });

  testWidgets('clique na marcação usa o mesmo destino de navegação', (
    tester,
  ) async {
    final setup = await _createOrchestrator();
    addTearDown(setup.annotations.dispose);
    addTearDown(setup.markings.dispose);

    await setup.markings.add(
      documentPath: '/livros/a.pdf',
      documentName: 'a.pdf',
      mode: MarkingMode.free,
      text: 'Trecho livre',
      page: 3,
      spans: const [
        MarkingSpan(
          page: 3,
          rects: [MarkingRect(left: 20, top: 200, right: 80, bottom: 180)],
        ),
      ],
    );
    final targets = <(int, PdfRect?)>[];
    void onNavigate(int page, [PdfRect? area]) {
      targets.add((page, area));
    }

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) =>
                setup.orchestrator.buildMarkingsManagementPanel(
                  context,
                  '/livros/a.pdf',
                  onNavigate,
                ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Trecho livre'));
    await tester.pumpAndSettle();

    expect(targets, hasLength(1));
    expect(targets.single.$1, 3);
    final area = targets.single.$2;
    expect(area, isNotNull);
    expect([area!.left, area.top, area.right, area.bottom], [20, 200, 80, 180]);
  });
}
