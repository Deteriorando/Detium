import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:detium/app/app.dart';
import 'package:detium/core/platform/app_platform.dart';
import 'package:detium/features/annotations/data/in_memory_annotations_repository.dart';
import 'package:detium/features/annotations/domain/annotation.dart';
import 'package:detium/features/annotations/domain/annotations_controller.dart';
import 'package:detium/features/annotations/presentation/widgets/annotations_panel.dart';
import 'package:detium/features/history/data/in_memory_history_repository.dart';
import 'package:detium/features/history/domain/reading_history.dart';
import 'package:detium/features/viewer/domain/pdf_selection.dart';
import 'package:detium/features/viewer/presentation/render/pdf_render_view.dart';
import 'package:detium/features/viewer/presentation/viewer_page.dart';
import 'package:detium/mobile/annotations/mobile_annotations_overlay.dart';
import 'package:detium/mobile/annotations/mobile_annotations_panel.dart';

void main() {
  tearDown(() {
    setDebugAppPlatformFamily(null);
  });

  testWidgets('MobileAnnotationsPanel lista anotações do documento', (
    tester,
  ) async {
    final controller = AnnotationsController(
      repository: InMemoryAnnotationsRepository(),
    );
    addTearDown(controller.dispose);
    await controller.load();
    await controller.add(
      documentPath: '/doc/a.pdf',
      documentName: 'a.pdf',
      name: 'Nota mobile',
      text: 'Trecho mobile',
      page: 3,
    );
    Annotation? opened;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 360,
            child: MobileAnnotationsPanel(
              controller: controller,
              documentPath: '/doc/a.pdf',
              onOpenAnnotation: (annotation) => opened = annotation,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Anotações'), findsOneWidget);
    expect(find.text('Nota mobile'), findsOneWidget);
    expect(find.text('Página 3'), findsOneWidget);

    await tester.tap(find.text('Nota mobile'));
    expect(opened, controller.annotations.single);
  });

  testWidgets(
    'no Android o leitor abre as anotações como folha inferior e fecha pelo botão',
    (tester) async {
      setDebugAppPlatformFamily(AppPlatformFamily.mobile);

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

      final renderSize = tester.getSize(
        find.byType(PdfRenderView, skipOffstage: false),
      );
      expect(renderSize.width, greaterThan(0));
      expect(renderSize.height, greaterThan(0));

      await tester.tap(find.byKey(const ValueKey('toggle-annotations')));
      await tester.pumpAndSettle();

      expect(find.byType(MobileAnnotationsOverlay), findsOneWidget);
      expect(find.byType(MobileAnnotationsPanel), findsNothing);
      expect(
        find.byKey(const ValueKey('mobile-annotations-sheet')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('painel-de-teste')), findsOneWidget);

      final sheet = tester.getRect(
        find.byKey(const ValueKey('mobile-annotations-sheet')),
      );
      final screenHeight =
          tester.view.physicalSize.height / tester.view.devicePixelRatio;
      expect(sheet.bottom, closeTo(screenHeight, 0.5));

      await tester.tapAt(const Offset(20, 100));
      await tester.pumpAndSettle();
      expect(find.byType(MobileAnnotationsOverlay), findsOneWidget);
      expect(find.byKey(const ValueKey('painel-de-teste')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('toggle-annotations')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('ir-para-pagina')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('painel-de-teste')), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );

  testWidgets('no Android o DetiumApp injeta o painel de anotações mobile', (
    tester,
  ) async {
    setDebugAppPlatformFamily(AppPlatformFamily.mobile);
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

    await tester.tap(find.byKey(const ValueKey('toggle-annotations')));
    await tester.pumpAndSettle();

    expect(find.byType(MobileAnnotationsPanel), findsOneWidget);
    expect(find.byType(AnnotationsPanel), findsNothing);
    expect(find.text('Anotações'), findsOneWidget);
    expect(find.text('Nenhum documento aberto.'), findsOneWidget);
    expect(find.byKey(const ValueKey('close-annotations')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('toggle-annotations')));
    await tester.pumpAndSettle();
    expect(find.byType(MobileAnnotationsPanel), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
