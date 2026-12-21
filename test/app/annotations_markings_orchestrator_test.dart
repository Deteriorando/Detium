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
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();

      final annotation = setup.annotations.annotations.single;
      final marking = setup.markings.markings.single;
      expect(annotation.name, 'Minha nota');
      expect(marking.mode, MarkingMode.annotation);
      expect(marking.annotationId, annotation.id);
      expect(marking.color, MarkingColor.green);

      await setup.orchestrator.removeAnnotation(annotation);
      expect(setup.annotations.annotations, isEmpty);
      expect(setup.markings.markings, isEmpty);
    },
  );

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
}
