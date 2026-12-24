import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:detium/core/platform/app_platform.dart';
import 'package:detium/features/annotations/data/in_memory_annotations_repository.dart';
import 'package:detium/features/annotations/domain/annotations_controller.dart';
import 'package:detium/features/annotations/presentation/widgets/annotations_panel.dart';
import 'package:detium/features/markings/domain/markings_controller.dart';
import 'package:detium/features/markings/presentation/widgets/markings_management_panel.dart';
import 'package:detium/features/viewer/domain/pdf_selection.dart';
import 'package:detium/features/viewer/presentation/viewer_page.dart';
import 'package:detium/features/viewer/presentation/widgets/panel_category_bar.dart';

import '../support/memory_markings_repository.dart';

void main() {
  tearDown(() => setDebugAppPlatformFamily(null));

  testWidgets('no celular as duas categorias usam a mesma folha', (
    tester,
  ) async {
    setDebugAppPlatformFamily(AppPlatformFamily.mobile);

    await tester.pumpWidget(
      MaterialApp(
        home: PdfViewerPage(
          initialSelection: const PdfSelectionSuccess(
            name: 'livro.pdf',
            path: '/caminho/que/nao/existe.pdf',
          ),
          annotationsPanelBuilder: (context, path, onGoToPage) => Center(
            child: TextButton(
              onPressed: () => PanelCategoryScope.maybeOf(
                context,
              )!.onSelect(PanelCategory.markings),
              child: const Text('ir para marcações'),
            ),
          ),
          markingsManagementPanelBuilder: (context, path, onGoToMarking) =>
              const SizedBox.expand(),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('toggle-annotations')));
    await tester.pumpAndSettle();
    final annotationsSheet = find.byKey(
      const ValueKey('mobile-annotations-sheet'),
    );
    final rect = tester.getRect(annotationsSheet);

    await tester.tap(find.text('ir para marcações'));
    await tester.pumpAndSettle();
    final markingsSheet = find.byKey(const ValueKey('mobile-markings-sheet'));
    expect(tester.getRect(markingsSheet), rect);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('no celular o painel usa a transparência e o desfoque', (
    tester,
  ) async {
    setDebugAppPlatformFamily(AppPlatformFamily.mobile);
    final markings = MarkingsController(
      repository: MemoryMarkingsRepository(),
    );
    addTearDown(markings.dispose);
    await markings.load();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MarkingsManagementPanel(
            controller: markings,
            documentPath: '/doc/a.pdf',
            mobile: true,
            opacity: 0.5,
            blur: 8,
          ),
        ),
      ),
    );

    final material = tester.widget<Material>(
      find.byKey(const ValueKey('markings-management-panel')),
    );
    expect(material.color!.a, closeTo(0.5, 0.01));
    expect(find.byType(BackdropFilter), findsOneWidget);
  });

  testWidgets('os botões do topo alternam a categoria do painel', (
    tester,
  ) async {
    setDebugAppPlatformFamily(AppPlatformFamily.desktop);
    final annotations = AnnotationsController(
      repository: InMemoryAnnotationsRepository(),
    );
    final markings = MarkingsController(
      repository: MemoryMarkingsRepository(),
    );
    addTearDown(annotations.dispose);
    addTearDown(markings.dispose);
    await annotations.load();
    await markings.load();

    await tester.pumpWidget(
      MaterialApp(
        home: PdfViewerPage(
          initialSelection: const PdfSelectionSuccess(
            name: 'livro.pdf',
            path: '/caminho/que/nao/existe.pdf',
          ),
          annotationsPanelBuilder: (context, path, onGoToPage) =>
              AnnotationsPanel(
                controller: annotations,
                documentPath: path,
                onOpenAnnotation: (_) {},
              ),
          markingsManagementPanelBuilder: (context, path, onGoToMarking) =>
              MarkingsManagementPanel(
                controller: markings,
                documentPath: path,
              ),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey('toggle-markings')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('toggle-annotations')));
    await tester.pumpAndSettle();
    expect(find.byType(AnnotationsPanel), findsOneWidget);
    expect(find.byType(MarkingsManagementPanel), findsNothing);

    await tester.tap(find.byKey(const ValueKey('panel-category-markings')));
    await tester.pumpAndSettle();
    expect(find.byType(AnnotationsPanel), findsNothing);
    expect(find.byType(MarkingsManagementPanel), findsOneWidget);

    // No desktop o botão de limpar fica no canto inferior direito.
    final panel = tester.getRect(find.byType(MarkingsManagementPanel));
    final clear = tester.getRect(
      find.byKey(const ValueKey('clear-document-markings')),
    );
    expect(panel.right - clear.right, lessThan(24));
    expect(panel.bottom - clear.bottom, lessThan(24));

    await tester.tap(find.byKey(const ValueKey('panel-category-annotations')));
    await tester.pumpAndSettle();
    expect(find.byType(AnnotationsPanel), findsOneWidget);
    expect(find.byType(MarkingsManagementPanel), findsNothing);

    // Nas marcações, o botão da AppBar fecha o painel.
    await tester.tap(find.byKey(const ValueKey('panel-category-markings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('toggle-annotations')));
    await tester.pumpAndSettle();
    expect(find.byType(AnnotationsPanel), findsNothing);
    expect(find.byType(MarkingsManagementPanel), findsNothing);
  });
}
