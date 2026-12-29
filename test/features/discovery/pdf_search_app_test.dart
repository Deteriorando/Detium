import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:detium/app/app.dart';
import 'package:detium/features/discovery/data/pdf_access.dart';
import 'package:detium/features/discovery/domain/pdf_discovery.dart';
import 'package:detium/features/discovery/domain/pdf_discovery_controller.dart';
import 'package:detium/features/history/data/in_memory_history_repository.dart';
import 'package:detium/features/history/domain/reading_history.dart';
import 'package:detium/features/library/data/in_memory_library_repository.dart';
import 'package:detium/features/library/domain/library_controller.dart';
import 'package:detium/features/library/domain/library_file_inspector.dart';
import 'package:detium/features/settings/domain/app_settings.dart';
import 'package:detium/features/settings/domain/settings_controller.dart';
import 'package:detium/features/settings/domain/settings_repository.dart';

class _MemorySettingsRepository implements SettingsRepository {
  _MemorySettingsRepository(this.stored);

  AppSettings? stored;

  @override
  Future<AppSettings?> load() async => stored;

  @override
  Future<void> save(AppSettings settings) async => stored = settings;

  @override
  Future<void> close() async {}
}

class _FakeDiscovery implements PdfDiscovery {
  final requests = <PdfDiscoveryRequest>[];

  @override
  Stream<PdfDiscoveryEvent> discover(PdfDiscoveryRequest request) {
    requests.add(request);
    return Stream<PdfDiscoveryEvent>.fromIterable(const [
      PdfDiscoveryCompletedEvent(foundCount: 0),
    ]);
  }
}

class _FakeInspector implements LibraryFileInspector {
  @override
  Future<LibraryFileMetadata?> inspect(String path) async => null;

  @override
  Future<String?> hash(String path) async => null;
}

void main() {
  testWidgets('DetiumApp pesquisa uma vez ao abrir com a busca ativada', (
    WidgetTester tester,
  ) async {
    final settings = SettingsController(
      repository: _MemorySettingsRepository(
        const AppSettings(
          autoPdfSearchEnabled: true,
          discoveryDirectories: [
            DiscoveryDirectory(path: '/docs', recursive: true),
          ],
        ),
      ),
    );
    addTearDown(settings.dispose);
    final history = ReadingHistory(
      repository: InMemoryReadingHistoryRepository(),
    );
    addTearDown(history.dispose);
    final library = LibraryController(
      repository: InMemoryLibraryRepository(),
      inspector: _FakeInspector(),
    );
    addTearDown(library.dispose);
    final fakeDiscovery = _FakeDiscovery();
    final discovery = PdfDiscoveryController(
      discovery: fakeDiscovery,
      library: library,
    );
    addTearDown(discovery.dispose);

    await tester.pumpWidget(
      DetiumApp(
        history: history,
        settings: settings,
        library: library,
        discoveryController: discovery,
        pdfAccess: PdfAccess(
          isGranted: () async => true,
          request: () async => true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(fakeDiscovery.requests, hasLength(1));
    expect(fakeDiscovery.requests.single.directories, const [
      DiscoveryDirectory(path: '/docs', recursive: true),
    ]);
    expect(
      find.byKey(const ValueKey('start-discovery-search')),
      findsOneWidget,
    );
  });
}
