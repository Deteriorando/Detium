import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:detium/features/discovery/data/pdf_access.dart';
import 'package:detium/features/discovery/domain/pdf_discovery.dart';
import 'package:detium/features/discovery/domain/pdf_discovery_controller.dart';
import 'package:detium/features/discovery/domain/pdf_search_coordinator.dart';
import 'package:detium/features/discovery/presentation/pdf_search_settings.dart';
import 'package:detium/features/library/domain/library_controller.dart';
import 'package:detium/features/settings/domain/app_settings.dart';
import 'package:detium/features/settings/domain/settings_controller.dart';
import 'package:detium/features/settings/domain/settings_repository.dart';

class _MemorySettingsRepository implements SettingsRepository {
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

class _FakeLibrary extends Fake implements LibraryController {
  @override
  Future<bool> isDuplicate({
    required String path,
    int? fileSize,
    DateTime? modifiedAt,
  }) async => false;
}

class _Harness {
  _Harness({
    required this.settings,
    required this.discoveryController,
    required this.coordinator,
    required this.access,
    required this.fakeDiscovery,
  });

  final SettingsController settings;
  final PdfDiscoveryController discoveryController;
  final PdfSearchCoordinator coordinator;
  final _FakeAccess access;
  final _FakeDiscovery fakeDiscovery;

  void dispose() {
    coordinator.dispose();
    discoveryController.dispose();
    settings.dispose();
  }
}

class _FakeAccess {
  _FakeAccess({this.granted = true});

  bool granted;
  int isGrantedCalls = 0;
  int requestCalls = 0;
  int openSettingsCalls = 0;

  late final PdfAccess access = PdfAccess(
    isGranted: () async {
      isGrantedCalls++;
      return granted;
    },
    request: () async {
      requestCalls++;
      return granted;
    },
    openSettings: () async {
      openSettingsCalls++;
      return true;
    },
  );
}

Future<_Harness> _buildHarness({
  required bool android,
  bool granted = true,
}) async {
  final settings = SettingsController(repository: _MemorySettingsRepository());
  await settings.load();
  final fakeDiscovery = _FakeDiscovery();
  final discoveryController = PdfDiscoveryController(
    discovery: fakeDiscovery,
    library: _FakeLibrary(),
  );
  final access = _FakeAccess(granted: granted);
  final coordinator = PdfSearchCoordinator(
    settings: settings,
    discovery: discoveryController,
    isAndroid: android,
    access: access.access,
  );
  addTearDown(() {
    coordinator.dispose();
    discoveryController.dispose();
    settings.dispose();
  });
  return _Harness(
    settings: settings,
    discoveryController: discoveryController,
    coordinator: coordinator,
    access: access,
    fakeDiscovery: fakeDiscovery,
  );
}

Future<void> _pumpSettings(WidgetTester tester, _Harness harness) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: PdfSearchSettings(
            controller: harness.settings,
            coordinator: harness.coordinator,
            access: harness.access.access,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('Android explica, pede permissão e só então ativa a busca', (
    WidgetTester tester,
  ) async {
    final harness = await _buildHarness(android: true);
    await _pumpSettings(tester, harness);

    final switchTile = find.byKey(const ValueKey('auto-pdf-search'));
    await tester.tap(switchTile);
    await tester.pump();

    expect(find.text('Permitir busca de PDFs?'), findsOneWidget);
    expect(find.textContaining('acesso aos arquivos'), findsOneWidget);
    await tester.tap(find.text('Agora não'));
    await tester.pumpAndSettle();

    expect(harness.settings.settings.autoPdfSearchEnabled, isFalse);
    expect(harness.access.requestCalls, 0);
    expect(harness.fakeDiscovery.requests, isEmpty);

    await tester.tap(switchTile);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('confirm-pdf-access')));
    await tester.pumpAndSettle();

    expect(harness.access.requestCalls, 1);
    expect(harness.settings.settings.autoPdfSearchEnabled, isTrue);
    expect(harness.coordinator.enabled, isTrue);
    expect(harness.fakeDiscovery.requests, hasLength(1));
    expect(
      harness.fakeDiscovery.requests.single.directories,
      PdfSearchCoordinator.androidDirectories,
    );
  });

  testWidgets('Android mantém desativado ao negar permissão e avisa', (
    WidgetTester tester,
  ) async {
    final harness = await _buildHarness(android: true, granted: false);
    await _pumpSettings(tester, harness);

    await tester.tap(find.byKey(const ValueKey('auto-pdf-search')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('confirm-pdf-access')));
    await tester.pump();
    await tester.pump();

    expect(harness.access.requestCalls, 1);
    expect(harness.settings.settings.autoPdfSearchEnabled, isFalse);
    expect(harness.coordinator.enabled, isFalse);
    expect(harness.fakeDiscovery.requests, isEmpty);
    expect(
      find.text('Sem permissão. Você ainda pode usar "Abrir PDF".'),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('Desktop ativa sem permissão e pede pasta quando não há', (
    WidgetTester tester,
  ) async {
    final harness = await _buildHarness(android: false);
    await _pumpSettings(tester, harness);

    await tester.tap(find.byKey(const ValueKey('auto-pdf-search')));
    await tester.pumpAndSettle();

    expect(harness.access.requestCalls, 0);
    expect(harness.settings.settings.autoPdfSearchEnabled, isTrue);
    expect(harness.fakeDiscovery.requests, isEmpty);
    expect(
      find.byKey(const ValueKey('auto-pdf-search-needs-directory')),
      findsOneWidget,
    );

    await harness.settings.addDiscoveryDirectory('/docs', recursive: true);
    await tester.pump();

    expect(
      find.byKey(const ValueKey('auto-pdf-search-needs-directory')),
      findsNothing,
    );
  });

  testWidgets('Configurações mostram como reativar permissão revogada', (
    WidgetTester tester,
  ) async {
    final harness = await _buildHarness(android: true, granted: false);
    await _pumpSettings(tester, harness);

    await tester.runAsync(() async {
      await harness.settings.setAutoPdfSearchEnabled(true);
      await Future<void>.delayed(Duration.zero);
    });
    await tester.pump();

    expect(harness.coordinator.permissionMissing, isTrue);
    expect(harness.fakeDiscovery.requests, isEmpty);
    expect(
      find.byKey(const ValueKey('auto-pdf-search-permission-missing')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('open-pdf-access-settings')));
    await tester.pump();
    expect(harness.access.openSettingsCalls, 1);

    harness.access.granted = true;
    await tester.tap(find.byKey(const ValueKey('restore-pdf-access-settings')));
    await tester.pumpAndSettle();

    expect(harness.coordinator.permissionMissing, isFalse);
    expect(harness.access.requestCalls, 1);
    expect(harness.fakeDiscovery.requests, hasLength(1));
    expect(
      find.byKey(const ValueKey('auto-pdf-search-permission-missing')),
      findsNothing,
    );
  });
}
