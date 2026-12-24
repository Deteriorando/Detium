import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:detium/features/markings/domain/marking.dart';
import 'package:detium/features/markings/domain/markings_controller.dart';
import 'package:detium/features/markings/presentation/widgets/markings_management_panel.dart';
import 'package:detium/features/viewer/domain/pdf_engine.dart';

import '../../support/memory_markings_repository.dart';

void main() {
  testWidgets('clicar no card abre a marcação; a lixeira não abre', (
    tester,
  ) async {
    final repository = MemoryMarkingsRepository();
    await repository.saveAll([
      Marking(
        id: 'm1',
        documentPath: '/livros/a.pdf',
        documentName: 'a.pdf',
        mode: MarkingMode.free,
        text: 'Trecho marcado',
        page: 3,
        color: MarkingColor.yellow,
        spans: const [
          MarkingSpan(
            page: 3,
            rects: [MarkingRect(left: 10, top: 100, right: 50, bottom: 90)],
          ),
        ],
        createdAt: DateTime(2026, 12, 23),
      ),
    ]);
    final controller = MarkingsController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();
    final opened = <Marking>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MarkingsManagementPanel(
            controller: controller,
            documentPath: '/livros/a.pdf',
            onOpenMarking: opened.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Trecho marcado'));
    await tester.pumpAndSettle();
    expect(opened.single.id, 'm1');

    await tester.tap(find.byKey(const ValueKey('remove-marking-id:m1')));
    await tester.pumpAndSettle();
    expect(opened, hasLength(1));
    expect(find.text('Trecho marcado'), findsNothing);
  });

  test('foco mantém o começo do trecho visível com zoom alto', () {
    const area = Rect.fromLTWH(100, 200, 400, 20);

    // Cabe na tela: centraliza o trecho.
    expect(PdfEngine.areaFocusPoint(area, 1000), area.center);

    // Mais largo que a tela: a borda esquerda continua dentro da área visível.
    final focus = PdfEngine.areaFocusPoint(area, 200);
    expect(focus.dx - 100, lessThanOrEqualTo(area.left));
    expect(focus.dy, area.center.dy);
  });
}
