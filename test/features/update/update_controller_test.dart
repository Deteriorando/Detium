import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:detium/features/update/domain/app_release.dart';
import 'package:detium/features/update/domain/update_controller.dart';
import 'package:detium/features/update/domain/update_platform.dart';

class _FakeUpdatePlatform extends UpdatePlatform {
  _FakeUpdatePlatform({
    this.requiresConfirmation = false,
    this.installResult = const UpdateInstallResult.started(),
  });

  final bool requiresConfirmation;
  final UpdateInstallResult installResult;
  final List<AppRelease> notifications = <AppRelease>[];
  final List<File> installedFiles = <File>[];
  var restartCalls = 0;

  @override
  bool matches(String assetName) => assetName == 'Detium-0.8.0.bin';

  @override
  bool get requiresInstallConfirmation => requiresConfirmation;

  @override
  Future<Directory> downloadDirectory() async => Directory.systemTemp;

  @override
  Future<UpdateInstallResult> install(
    File file,
    AppRelease release, {
    void Function(String message)? onStatus,
  }) async {
    installedFiles.add(file);
    onStatus?.call('Instalando…');
    return installResult;
  }

  @override
  Future<void> showNotification(AppRelease release) async {
    notifications.add(release);
  }

  @override
  Future<void> restart() async {
    restartCalls++;
  }
}

final _release = AppRelease(
  tagName: 'v0.8.0',
  notes: 'Notas',
  pageUrl: 'https://github.com/Deteriorando/Detium/releases/tag/v0.8.0',
  assets: <ReleaseAsset>[
    ReleaseAsset(
      name: 'Detium-0.8.0.bin',
      downloadUrl: 'https://example.invalid/Detium-0.8.0.bin',
      size: 3,
      digest: 'sha256:${'0' * 64}',
    ),
  ],
);

void main() {
  test('falha ao ler a versão não consulta a rede nem abre diálogo', () async {
    var fetchCalls = 0;
    final platform = _FakeUpdatePlatform();
    final controller = UpdateController(
      platform: platform,
      fetchLatest: () async {
        fetchCalls++;
        return _release;
      },
      download: ({
        required asset,
        required directory,
        required isCancelled,
        required onProgress,
      }) async => File('/tmp/nao-usado'),
      loadCurrentVersion: () async => throw StateError('sem versão'),
    );
    addTearDown(controller.dispose);

    await controller.initialize();

    expect(fetchCalls, 0);
    expect(controller.phase, UpdatePhase.idle);
    expect(controller.dialogRevision, 0);
    expect(controller.checkMessage, isNull);
    expect(platform.notifications, isEmpty);
  });

  test(
    'verificação automática silencia erro e manual mostra mensagem',
    () async {
      final platform = _FakeUpdatePlatform();
      final controller = UpdateController(
        platform: platform,
        fetchLatest: () async => throw const HttpException('sem conexão'),
        download: ({
          required asset,
          required directory,
          required isCancelled,
          required onProgress,
        }) async => File('/tmp/nao-usado'),
        loadCurrentVersion: () async => '0.7.0',
      );
      addTearDown(controller.dispose);

      await controller.checkForUpdates(manual: false);
      expect(controller.phase, UpdatePhase.idle);
      expect(controller.checkMessage, isNull);

      await controller.checkForUpdates(manual: true);
      expect(controller.phase, UpdatePhase.idle);
      expect(controller.checkMessage, contains('sem conexão'));
    },
  );

  test('release mais nova notifica e abre o diálogo', () async {
    final platform = _FakeUpdatePlatform();
    final controller = UpdateController(
      platform: platform,
      fetchLatest: () async => _release,
      download: ({
        required asset,
        required directory,
        required isCancelled,
        required onProgress,
      }) async => File('/tmp/nao-usado'),
      loadCurrentVersion: () async => '0.7.0',
    );
    addTearDown(controller.dispose);

    await controller.checkForUpdates(manual: false);
    await Future<void>.delayed(Duration.zero);

    expect(controller.phase, UpdatePhase.available);
    expect(controller.currentVersion, '0.7.0');
    expect(controller.latestRelease?.version, '0.8.0');
    expect(controller.selectedAsset?.name, 'Detium-0.8.0.bin');
    expect(controller.dialogRevision, 1);
    expect(platform.notifications, hasLength(1));
  });

  test('versão igual não notifica nem abre diálogo', () async {
    final platform = _FakeUpdatePlatform();
    final controller = UpdateController(
      platform: platform,
      fetchLatest: () async => _release,
      download: ({
        required asset,
        required directory,
        required isCancelled,
        required onProgress,
      }) async => File('/tmp/nao-usado'),
      loadCurrentVersion: () async => '0.8.0',
    );
    addTearDown(controller.dispose);

    await controller.checkForUpdates(manual: true);

    expect(controller.phase, UpdatePhase.upToDate);
    expect(controller.dialogRevision, 0);
    expect(controller.checkMessage, contains('já está na versão mais recente'));
    expect(platform.notifications, isEmpty);
  });

  test('Windows pede confirmação e salva dados antes de instalar', () async {
    final platform = _FakeUpdatePlatform(requiresConfirmation: true);
    final temp = await Directory.systemTemp.createTemp('detium-controller');
    addTearDown(() => temp.delete(recursive: true));
    final downloaded = File('${temp.path}/Detium-0.8.0.bin');
    final events = <String>[];
    final controller = UpdateController(
      platform: platform,
      fetchLatest: () async => _release,
      download:
          ({
            required asset,
            required directory,
            required isCancelled,
            required onProgress,
          }) async {
            await downloaded.writeAsBytes(<int>[1, 2, 3]);
            onProgress(1);
            return downloaded;
          },
      loadCurrentVersion: () async => '0.7.0',
      savePendingData: () async => events.add('save'),
    );
    addTearDown(controller.dispose);
    platform.installedFiles.clear();
    await controller.checkForUpdates(manual: false);

    await controller.startUpdate();
    expect(controller.phase, UpdatePhase.awaitingConfirmation);
    expect(controller.progress, 1);
    expect(platform.installedFiles, isEmpty);

    await controller.confirmInstall();
    expect(events, <String>['save']);
    expect(platform.installedFiles, <File>[downloaded]);
    expect(controller.phase, UpdatePhase.installLaunched);
  });

  test('Linux pede reinício e executa restart após salvar dados', () async {
    final platform = _FakeUpdatePlatform(
      installResult: const UpdateInstallResult.restartRequired(),
    );
    final downloaded = File('/tmp/Detium-0.8.0.bin');
    var saved = false;
    final controller = UpdateController(
      platform: platform,
      fetchLatest: () async => _release,
      download: ({
        required asset,
        required directory,
        required isCancelled,
        required onProgress,
      }) async => downloaded,
      loadCurrentVersion: () async => '0.7.0',
      savePendingData: () async => saved = true,
    );
    addTearDown(controller.dispose);
    await controller.checkForUpdates(manual: false);

    await controller.startUpdate();
    expect(controller.phase, UpdatePhase.restartRequired);
    expect(controller.currentVersion, '0.8.0');

    await controller.restartNow();
    expect(saved, isTrue);
    expect(platform.restartCalls, 1);
  });

  test('sem arquivo compatível falha e abre a página da release', () async {
    final platform = _FakeUpdatePlatform();
    final opened = <Uri>[];
    final controller = UpdateController(
      platform: platform,
      fetchLatest: () async => const AppRelease(
        tagName: 'v0.8.0',
        notes: '',
        pageUrl: 'https://github.com/Deteriorando/Detium/releases/tag/v0.8.0',
        assets: <ReleaseAsset>[],
      ),
      download: ({
        required asset,
        required directory,
        required isCancelled,
        required onProgress,
      }) async => File('/tmp/nao-usado'),
      loadCurrentVersion: () async => '0.7.0',
      openUrl: (url) async {
        opened.add(url);
        return true;
      },
    );
    addTearDown(controller.dispose);
    await controller.checkForUpdates(manual: false);

    await controller.startUpdate();

    expect(controller.phase, UpdatePhase.failed);
    expect(opened, hasLength(1));
    expect(opened.single.path, contains('/releases/tag/v0.8.0'));
  });
}
