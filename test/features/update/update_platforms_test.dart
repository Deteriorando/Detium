import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:detium/features/update/data/android_update_platform.dart';
import 'package:detium/features/update/data/linux_update_platform.dart';
import 'package:detium/features/update/data/windows_update_platform.dart';
import 'package:detium/features/update/domain/app_release.dart';
import 'package:detium/features/update/domain/update_platform.dart';

const _release = AppRelease(
  tagName: 'v0.8.0',
  notes: '',
  pageUrl: 'https://github.com/Deteriorando/Detium/releases/tag/v0.8.0',
  assets: <ReleaseAsset>[],
);

void main() {
  group('escolha do arquivo por plataforma', () {
    test('Android aceita apenas o APK da release', () {
      final platform = AndroidUpdatePlatform(
        isInstallPermissionGranted: () async => true,
        requestInstallPermission: () async => true,
        verifyApk: (_) async => null,
        launchInstaller: (_) async => true,
      );
      expect(platform.matches('Detium-0.8.0.apk'), isTrue);
      expect(platform.matches('Detium-0.8.0-x86_64.AppImage'), isFalse);
      expect(platform.matches('outro-0.8.0.apk'), isFalse);
      expect(platform.matches('Detium-0.8.0.apk.bak'), isFalse);
    });

    test('Linux aceita apenas a AppImage x86_64', () {
      final platform = LinuxUpdatePlatform(environment: const {});
      expect(platform.matches('Detium-0.8.0-x86_64.AppImage'), isTrue);
      expect(platform.matches('Detium-0.8.0-aarch64.AppImage'), isFalse);
      expect(platform.matches('Detium-0.8.0.apk'), isFalse);
    });

    test('Windows aceita apenas o instalador Inno Setup', () {
      final platform = WindowsUpdatePlatform(
        tempDirectoryProvider: () async => Directory.systemTemp,
        startProcess: (_, _) async => throw UnimplementedError(),
        exitApp: (_) {},
      );
      expect(platform.matches('Detium-0.8.0-windows-setup.exe'), isTrue);
      expect(platform.matches('Detium-0.8.0.exe'), isFalse);
      expect(platform.matches('Detium-0.8.0.apk'), isFalse);
    });
  });

  group('Linux', () {
    test('sem APPIMAGE não permite atualização automática', () async {
      final platform = LinuxUpdatePlatform(
        environment: const <String, String>{},
        architecture: 'x86_64',
        runProcess: (_, _) async => ProcessResult(0, 0, '', ''),
      );

      await expectLater(
        platform.downloadDirectory(),
        throwsA(isA<UpdateUnsupportedException>()),
      );
      final result = await platform.install(
        File('/tmp/Detium-0.8.0-x86_64.AppImage'),
        _release,
      );
      expect(result.outcome, UpdateInstallOutcome.failed);
      expect(result.openReleasePage, isTrue);
    });

    test('arquitetura diferente de x86_64 abre apenas a página', () async {
      final platform = LinuxUpdatePlatform(
        environment: const <String, String>{
          'APPIMAGE': '/tmp/Detium-0.7.0-x86_64.AppImage',
        },
        architecture: 'aarch64',
        runProcess: (_, _) async => ProcessResult(0, 0, '', ''),
      );

      await expectLater(
        platform.downloadDirectory(),
        throwsA(isA<UpdateUnsupportedException>()),
      );
    });
  });

  group('Android', () {
    test('sem permissão para instalar pacotes explica e não instala', () async {
      var requested = false;
      var verified = false;
      var launched = false;
      final platform = AndroidUpdatePlatform(
        cacheDirectoryProvider: () async => Directory.systemTemp,
        isInstallPermissionGranted: () async => false,
        requestInstallPermission: () async {
          requested = true;
          return false;
        },
        openSettings: () async {},
        verifyApk: (_) async {
          verified = true;
          return null;
        },
        launchInstaller: (_) async {
          launched = true;
          return true;
        },
      );

      final result = await platform.install(
        File('/tmp/Detium-0.8.0.apk'),
        _release,
      );

      expect(requested, isTrue);
      expect(verified, isFalse);
      expect(launched, isFalse);
      expect(result.outcome, UpdateInstallOutcome.permissionDenied);
      expect(result.message, isNotNull);
    });

    test('assinatura divergente não inicia o instalador', () async {
      var launched = false;
      final platform = AndroidUpdatePlatform(
        isInstallPermissionGranted: () async => true,
        requestInstallPermission: () async => true,
        verifyApk: (_) async =>
            'A assinatura do APK baixado é diferente da assinatura do Detium '
            'instalado. Por segurança a instalação foi cancelada.',
        launchInstaller: (_) async {
          launched = true;
          return true;
        },
      );
      final temp = await Directory.systemTemp.createTemp('detium-apk-test');
      addTearDown(() => temp.delete(recursive: true));
      final apk = File('${temp.path}/Detium-0.8.0.apk');
      await apk.writeAsBytes(<int>[1, 2, 3]);

      final result = await platform.install(apk, _release);

      expect(launched, isFalse);
      expect(result.outcome, UpdateInstallOutcome.failed);
      expect(result.openReleasePage, isTrue);
      expect(result.message, contains('assinatura'));
    });
  });
}
