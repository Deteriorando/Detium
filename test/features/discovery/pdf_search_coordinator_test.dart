import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:detium/features/discovery/data/pdf_access.dart';
import 'package:detium/features/discovery/domain/pdf_discovery.dart';
import 'package:detium/features/discovery/domain/pdf_discovery_controller.dart';
import 'package:detium/features/discovery/domain/pdf_search_coordinator.dart';
import 'package:detium/features/library/domain/library_controller.dart';
import 'package:detium/features/settings/domain/app_settings.dart';
import 'package:detium/features/settings/domain/settings_controller.dart';
import 'package:detium/features/settings/domain/settings_repository.dart';

void main() {
  late PdfDiscoveryController controller;
  late SettingsController settings;
  late _FakeAccess access;

  Future<PdfSearchCoordinator> build({
    bool android = true,
    bool granted = true,
    AppSettings? saved,
    PdfDiscovery? fakeDiscovery,
  }) async {
    final discovery = fakeDiscovery ?? _FakeDiscovery();
    access = _FakeAccess(granted);
    settings = SettingsController(repository: _FakeSettings(saved));
    controller = PdfDiscoveryController(
      discovery: discovery,
      library: _FakeLibrary(),
    );
    addTearDown(controller.dispose);
    addTearDown(settings.dispose);
    final coordinator = PdfSearchCoordinator(
      settings: settings,
      discovery: controller,
      isAndroid: android,
      access: access.access,
    );
    addTearDown(coordinator.dispose);
    await settings.load();
    await pumpEventQueue();
    return coordinator;
  }

  test('começa desativada e não pede permissão nem pesquisa', () async {
    await build();
    expect(settings.settings.autoPdfSearchEnabled, isFalse);
    expect(AppSettings.fromJson({}).autoPdfSearchEnabled, isFalse);
    expect(access.isGrantedCalls, 0);
    expect(access.requestCalls, 0);
    expect(controller.hasSearched, isFalse);
  });

  test('permissão negada mantém desativada e não pesquisa', () async {
    final coordinator = await build(granted: false);
    expect(await coordinator.enable(), isFalse);
    await pumpEventQueue();
    expect(coordinator.enabled, isFalse);
    expect(access.requestCalls, 1);
    expect(controller.hasSearched, isFalse);
  });

  test('ativada pesquisa uma vez ao abrir no Android', () async {
    final discovery = _FakeDiscovery();
    final coordinator = await build(
      saved: const AppSettings(autoPdfSearchEnabled: true),
      fakeDiscovery: discovery,
    );
    expect(coordinator.enabled, isTrue);
    expect(access.isGrantedCalls, 1);
    expect(access.requestCalls, 0);
    expect(discovery.requests, hasLength(1));
    expect(
      discovery.requests.single.directories,
      PdfSearchCoordinator.androidDirectories,
    );
  });

  test('permissão revogada não pesquisa e permite reativar', () async {
    final discovery = _FakeDiscovery();
    final coordinator = await build(
      granted: false,
      saved: const AppSettings(autoPdfSearchEnabled: true),
      fakeDiscovery: discovery,
    );
    expect(coordinator.permissionMissing, isTrue);
    expect(discovery.requests, isEmpty);

    access.granted = true;
    await coordinator.restoreAccess();
    await pumpEventQueue();

    expect(access.requestCalls, 1);
    expect(coordinator.permissionMissing, isFalse);
    expect(discovery.requests, hasLength(1));
  });

  test('desativar no Android cancela a busca e limpa resultados', () async {
    final discovery = _ControlledDiscovery();
    final coordinator = await build(
      saved: const AppSettings(autoPdfSearchEnabled: true),
      fakeDiscovery: discovery,
    );
    final request = discovery.requests.single;
    final events = discovery.controllers.single;
    events.add(
      PdfFoundEvent(
        DiscoveredPdf(
          path: '/storage/emulated/0/livro.pdf',
          name: 'livro.pdf',
          size: 10,
          modifiedAt: DateTime(2026, 1, 1),
        ),
      ),
    );
    await pumpEventQueue();
    expect(controller.results, hasLength(1));
    expect(controller.isRunning, isTrue);

    await coordinator.disable();
    await pumpEventQueue();

    expect(request.cancellation.isCancelled, isTrue);
    expect(controller.results, isEmpty);
    expect(controller.hasSearched, isFalse);
    expect(controller.isRunning, isFalse);
    await events.close();
  });

  test(
    'desktop ativado usa as pastas cadastradas e pesquisa uma vez',
    () async {
      final discovery = _FakeDiscovery();
      final coordinator = await build(
        android: false,
        saved: const AppSettings(
          discoveryDirectories: [
            DiscoveryDirectory(path: '/docs', recursive: true),
          ],
        ),
        fakeDiscovery: discovery,
      );
      await coordinator.enable();
      await pumpEventQueue();

      expect(coordinator.enabled, isTrue);
      expect(discovery.requests, hasLength(1));
      expect(discovery.requests.single.directories, const [
        DiscoveryDirectory(path: '/docs', recursive: true),
      ]);
      expect(access.isGrantedCalls, 0);
      expect(access.requestCalls, 0);
    },
  );

  test('desktop sem pastas permanece ativado e não pesquisa', () async {
    final discovery = _FakeDiscovery();
    final coordinator = await build(android: false, fakeDiscovery: discovery);
    await coordinator.enable();
    await pumpEventQueue();

    expect(coordinator.enabled, isTrue);
    expect(discovery.requests, isEmpty);
  });

  test('desktop desativado continua permitindo busca manual', () async {
    final discovery = _FakeDiscovery();
    final coordinator = await build(
      android: false,
      saved: const AppSettings(
        discoveryDirectories: [DiscoveryDirectory(path: '/docs')],
      ),
      fakeDiscovery: discovery,
    );
    expect(coordinator.enabled, isFalse);

    await coordinator.search();
    expect(discovery.requests, hasLength(1));
  });

  test(
    'desativar no desktop cancela só a busca automática em andamento',
    () async {
      final discovery = _ControlledDiscovery();
      final coordinator = await build(
        android: false,
        saved: const AppSettings(
          autoPdfSearchEnabled: true,
          discoveryDirectories: [DiscoveryDirectory(path: '/docs')],
        ),
        fakeDiscovery: discovery,
      );
      final automatic = discovery.requests.single;
      expect(automatic.cancellation.isCancelled, isFalse);

      await coordinator.disable();
      await pumpEventQueue();
      expect(automatic.cancellation.isCancelled, isTrue);

      discovery.completeLast();
      await pumpEventQueue();

      unawaited(coordinator.search());
      await pumpEventQueue();
      expect(discovery.requests, hasLength(2));
      expect(discovery.requests.last.cancellation.isCancelled, isFalse);
      discovery.completeLast();
      await pumpEventQueue();
    },
  );

  test('Android só pesquisa manualmente com o recurso ativado', () async {
    final discovery = _FakeDiscovery();
    final coordinator = await build(fakeDiscovery: discovery);
    await coordinator.search();
    expect(discovery.requests, isEmpty);

    await coordinator.enable();
    await pumpEventQueue();
    await coordinator.search();
    expect(discovery.requests, hasLength(2));
    expect(
      discovery.requests.last.directories,
      PdfSearchCoordinator.androidDirectories,
    );
  });
}

class _FakeAccess {
  _FakeAccess(this.granted);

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

class _FakeDiscovery implements PdfDiscovery {
  final requests = <PdfDiscoveryRequest>[];

  @override
  Stream<PdfDiscoveryEvent> discover(PdfDiscoveryRequest request) async* {
    requests.add(request);
    yield const PdfDiscoveryCompletedEvent(foundCount: 0);
  }
}

class _ControlledDiscovery implements PdfDiscovery {
  final requests = <PdfDiscoveryRequest>[];
  final controllers = <StreamController<PdfDiscoveryEvent>>[];

  @override
  Stream<PdfDiscoveryEvent> discover(PdfDiscoveryRequest request) {
    requests.add(request);
    final c = StreamController<PdfDiscoveryEvent>();
    controllers.add(c);
    return c.stream;
  }

  void completeLast() {
    final c = controllers.last;
    if (c.isClosed) return;
    c.add(const PdfDiscoveryCompletedEvent(foundCount: 0));
    c.close();
  }
}

class _FakeSettings implements SettingsRepository {
  _FakeSettings(this.saved);

  AppSettings? saved;

  @override
  Future<AppSettings?> load() async => saved;

  @override
  Future<void> save(AppSettings settings) async => saved = settings;

  @override
  Future<void> close() async {}
}

class _FakeLibrary extends Fake implements LibraryController {
  @override
  Future<bool> isDuplicate({
    required String path,
    int? fileSize,
    DateTime? modifiedAt,
  }) async => false;
}
