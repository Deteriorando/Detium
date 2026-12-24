import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:detium/features/annotations/data/in_memory_annotations_repository.dart';
import 'package:detium/features/annotations/domain/annotations_controller.dart';
import 'package:detium/features/annotations/presentation/widgets/annotations_panel.dart';
import 'package:detium/features/markings/domain/marking.dart';
import 'package:detium/features/markings/domain/markings_controller.dart';
import 'package:detium/features/markings/presentation/widgets/markings_management_panel.dart';

import '../support/memory_markings_repository.dart';

const _path = '/doc/a.pdf';

Future<Marking> _mark(
  MarkingsController controller,
  String text, {
  MarkingMode mode = MarkingMode.free,
  String? annotationId,
}) {
  return controller.add(
    documentPath: _path,
    documentName: 'a.pdf',
    mode: mode,
    annotationId: annotationId,
    text: text,
    page: 1,
    spans: const [],
  );
}

void main() {
  testWidgets('painel de marcações ignora e preserva as de anotação', (
    tester,
  ) async {
    final controller = MarkingsController(
      repository: MemoryMarkingsRepository(),
    );
    addTearDown(controller.dispose);
    await controller.load();
    await _mark(controller, 'Trecho livre');
    final linked = await _mark(
      controller,
      'Trecho anotado',
      mode: MarkingMode.annotation,
      annotationId: 'a1',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MarkingsManagementPanel(
            controller: controller,
            documentPath: _path,
          ),
        ),
      ),
    );

    expect(find.text('Trecho livre'), findsOneWidget);
    expect(find.text('Trecho anotado'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('clear-document-markings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('clear-markings-confirm')));
    await tester.pumpAndSettle();

    expect(controller.forDocument(_path), [linked]);
  });

  testWidgets('limpar anotações pede confirmação e poupa outros documentos', (
    tester,
  ) async {
    final controller = AnnotationsController(
      repository: InMemoryAnnotationsRepository(),
    );
    addTearDown(controller.dispose);
    await controller.load();
    for (final path in [_path, _path, '/doc/b.pdf']) {
      await controller.add(
        documentPath: path,
        documentName: 'doc.pdf',
        name: 'Nota',
        text: 'Trecho',
        page: 1,
      );
    }

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnnotationsPanel(
            controller: controller,
            documentPath: _path,
            onOpenAnnotation: (_) {},
          ),
        ),
      ),
    );
    final button = find.byKey(const ValueKey('clear-document-annotations'));

    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('clear-annotations-cancel')));
    await tester.pumpAndSettle();
    expect(controller.forDocument(_path), hasLength(2));

    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('clear-annotations-confirm')));
    await tester.pumpAndSettle();
    expect(controller.forDocument(_path), isEmpty);
    expect(controller.forDocument('/doc/b.pdf'), hasLength(1));
  });
}
