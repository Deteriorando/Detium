import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:detium/app/controllers/annotations_markings_orchestrator.dart';
import 'package:detium/app/controllers/app_pages_controller.dart';
import 'package:detium/app/controllers/reading_history_recorder.dart';
import 'package:detium/features/annotations/data/in_memory_annotations_repository.dart';
import 'package:detium/features/annotations/domain/annotations_controller.dart';
import 'package:detium/features/history/data/in_memory_history_repository.dart';
import 'package:detium/features/history/domain/reading_history.dart';
import 'package:detium/features/history/domain/reading_history_entry.dart';
import 'package:detium/features/library/domain/library_document.dart';
import 'package:detium/features/markings/domain/marking.dart';
import 'package:detium/features/markings/domain/markings_controller.dart';
import 'package:detium/features/settings/domain/app_settings.dart';
import 'package:detium/features/settings/domain/settings_controller.dart';
import 'package:detium/features/settings/domain/settings_repository.dart';
import 'package:detium/features/settings/presentation/settings_page.dart';
import 'package:detium/features/settings/presentation/viewer_settings_page.dart';
import 'package:detium/features/viewer/domain/overlay_appearance.dart';
import 'package:detium/features/viewer/domain/pdf_selection.dart';
import 'package:detium/features/viewer/domain/performance/performance_metric.dart';
import 'package:detium/features/viewer/presentation/viewer_page.dart';

import '../support/memory_markings_repository.dart';

class _MemorySettingsRepository implements SettingsRepository {
  @override
  Future<AppSettings?> load() async => null;

  @override
  Future<void> save(AppSettings settings) async {}

  @override
  Future<void> close() async {}
}

Future<
  ({
    AppPagesController pages,
    SettingsController settings,
    ReadingHistory history,
    AnnotationsController annotations,
    MarkingsController markings,
    ValueNotifier<PerformanceMetricsConfig> performance,
    ValueNotifier<double> scroll,
    ValueNotifier<bool> followsPdf,
    ValueNotifier<ViewerOverlayAppearance> appearance,
  })
>
_setup({PdfPicker? pickPdf}) async {
  final history = ReadingHistory(
    repository: InMemoryReadingHistoryRepository(),
  );
  final annotations = AnnotationsController(
    repository: InMemoryAnnotationsRepository(),
  );
  final markings = MarkingsController(repository: MemoryMarkingsRepository());
  final settings = SettingsController(repository: _MemorySettingsRepository());
  await Future.wait([
    history.load(),
    annotations.load(),
    markings.load(),
    settings.load(),
  ]);
  final performance = ValueNotifier(const PerformanceMetricsConfig());
  final scroll = ValueNotifier(0.4);
  final followsPdf = ValueNotifier(false);
  final appearance = ValueNotifier(const ViewerOverlayAppearance());
  final orchestrator = AnnotationsMarkingsOrchestrator(
    annotations: annotations,
    markings: markings,
    settingsController: settings,
    highlightColor: () => MarkingColor.yellow,
  );
  final pages = AppPagesController(
    settingsController: settings,
    pickPdf: pickPdf ?? () async => const PdfSelectionCancelled(),
    historyRecorder: ReadingHistoryRecorder(history: history),
    annotationsOrchestrator: orchestrator,
    performanceConfig: performance,
    mouseScrollAmount: scroll,
    contextMenuFollowsPdf: followsPdf,
    overlayAppearance: appearance,
  );
  return (
    pages: pages,
    settings: settings,
    history: history,
    annotations: annotations,
    markings: markings,
    performance: performance,
    scroll: scroll,
    followsPdf: followsPdf,
    appearance: appearance,
  );
}

void main() {
  testWidgets('abre as telas de configurações pelo controlador de páginas', (
    tester,
  ) async {
    final setup = await _setup();
    addTearDown(setup.history.dispose);
    addTearDown(setup.annotations.dispose);
    addTearDown(setup.markings.dispose);
    addTearDown(setup.settings.dispose);
    addTearDown(setup.performance.dispose);
    addTearDown(setup.scroll.dispose);
    addTearDown(setup.followsPdf.dispose);
    addTearDown(setup.appearance.dispose);

    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: setup.pages.navigatorKey,
        home: const Scaffold(body: Text('Home')),
      ),
    );

    setup.pages.openSettings();
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);

    setup.pages.navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    setup.pages.openViewerSettings();
    await tester.pumpAndSettle();
    expect(find.byType(ViewerSettingsPage), findsOneWidget);
  });

  testWidgets('só abre o leitor para PDF validado e repassa a página inicial', (
    tester,
  ) async {
    final tempDir = await tester.runAsync(
      () => Directory.systemTemp.createTemp('detium_pages_'),
    );
    addTearDown(() async {
      await tempDir!.delete(recursive: true);
    });
    final pdf = File('${tempDir!.path}/livro.pdf');
    await tester.runAsync(() => pdf.writeAsBytes([1, 2, 3]));

    final setup = await _setup(
      pickPdf: () async =>
          PdfSelectionSuccess(name: 'livro.pdf', path: pdf.path),
    );
    addTearDown(setup.history.dispose);
    addTearDown(setup.annotations.dispose);
    addTearDown(setup.markings.dispose);
    addTearDown(setup.settings.dispose);
    addTearDown(setup.performance.dispose);
    addTearDown(setup.scroll.dispose);
    addTearDown(setup.followsPdf.dispose);
    addTearDown(setup.appearance.dispose);

    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: setup.pages.navigatorKey,
        home: const Scaffold(body: Text('Home')),
      ),
    );

    final error = await tester.runAsync(
      () => setup.pages.openRecent(
        ReadingHistoryEntry(
          path: '${tempDir.path}/nao_existe.pdf',
          name: 'sumido.pdf',
          pageCount: 10,
          lastPage: 4,
          lastOpenedAt: DateTime(2026, 12, 21),
        ),
      ),
    );
    expect(error, contains('Arquivo não encontrado'));
    await tester.pump();
    expect(find.byType(PdfViewerPage), findsNothing);

    final result = await tester.runAsync(
      () => setup.pages.openRecent(
        ReadingHistoryEntry(
          path: pdf.path,
          name: 'livro.pdf',
          pageCount: 20,
          lastPage: 7,
          lastOpenedAt: DateTime(2026, 12, 21),
        ),
      ),
    );
    expect(result, isNull);
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 100));

    final viewer = tester.widget<PdfViewerPage>(find.byType(PdfViewerPage));
    expect(viewer.initialPage, 7);
    expect(viewer.initialSelection.path, pdf.path);
    expect(viewer.annotationsPanelBuilder, isNotNull);
    expect(viewer.onAnnotateSelection, isNotNull);
    expect(viewer.onConventionalMarking, isNotNull);

    // Desmonta o leitor para encerrar timers/recursos assíncronos do teste.
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets(
    'abre documento da biblioteca pelo caminho salvo e retoma a página',
    (tester) async {
      final tempDir = await tester.runAsync(
        () => Directory.systemTemp.createTemp('detium_library_open_'),
      );
      addTearDown(() async {
        await tempDir!.delete(recursive: true);
      });
      final pdf = File('${tempDir!.path}/livro.pdf');
      await tester.runAsync(() => pdf.writeAsBytes([1, 2, 3]));

      final setup = await _setup();
      addTearDown(setup.history.dispose);
      addTearDown(setup.annotations.dispose);
      addTearDown(setup.markings.dispose);
      addTearDown(setup.settings.dispose);
      addTearDown(setup.performance.dispose);
      addTearDown(setup.scroll.dispose);
      addTearDown(setup.followsPdf.dispose);
      addTearDown(setup.appearance.dispose);

      await setup.history.recordOpened(
        path: '${tempDir.path}/./livro.pdf',
        name: 'livro.pdf',
        pageCount: 20,
        pageNumber: 11,
      );

      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: setup.pages.navigatorKey,
          home: const Scaffold(body: Text('Home')),
        ),
      );

      final result = await tester.runAsync(
        () => setup.pages.openLibraryDocument(
          LibraryDocument(
            id: 1,
            path: pdf.path,
            name: 'livro.pdf',
            isFavorite: true,
            addedAt: DateTime(2026, 12, 21),
          ),
        ),
      );
      expect(result, isNull);
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));

      final viewer = tester.widget<PdfViewerPage>(find.byType(PdfViewerPage));
      expect(viewer.initialSelection.path, pdf.path);
      expect(viewer.initialPage, 11);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );
}
