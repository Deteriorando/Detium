import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../domain/app_release.dart';
import '../domain/update_platform.dart';

/// Atualização no Android por download de APK e instalador do sistema.
class AndroidUpdatePlatform extends UpdatePlatform {
  AndroidUpdatePlatform({
    Future<Directory> Function()? cacheDirectoryProvider,
    Future<bool> Function()? isInstallPermissionGranted,
    Future<bool> Function()? requestInstallPermission,
    Future<void> Function()? openSettings,
    Future<String?> Function(String path)? verifyApk,
    Future<bool> Function(String path)? launchInstaller,
  }) : _cacheDirectoryProvider =
           cacheDirectoryProvider ?? getTemporaryDirectory,
       _isInstallPermissionGranted =
           isInstallPermissionGranted ??
           (() async => Permission.requestInstallPackages.isGranted),
       _requestInstallPermission =
           requestInstallPermission ??
           (() async =>
               (await Permission.requestInstallPackages.request()).isGranted),
       _openSettings = openSettings ?? openAppSettings,
       _verifyApk = verifyApk ?? _defaultVerifyApk,
       _launchInstaller = launchInstaller ?? _defaultLaunchInstaller;

  static const MethodChannel _updateChannel = MethodChannel(
    'com.deteriorando.detium/update',
  );

  final Future<Directory> Function() _cacheDirectoryProvider;
  final Future<bool> Function() _isInstallPermissionGranted;
  final Future<bool> Function() _requestInstallPermission;
  final Future<void> Function() _openSettings;
  final Future<String?> Function(String path) _verifyApk;
  final Future<bool> Function(String path) _launchInstaller;

  @override
  bool matches(String assetName) {
    return assetName.startsWith('Detium-') &&
        assetName.endsWith('.apk') &&
        !assetName.contains('/') &&
        !assetName.contains(r'\');
  }

  @override
  Future<Directory> downloadDirectory() async {
    final cache = await _cacheDirectoryProvider();
    final directory = Directory(p.join(cache.path, 'updates'));
    await directory.create(recursive: true);
    return directory;
  }

  @override
  Future<UpdateInstallResult> install(
    File file,
    AppRelease release, {
    void Function(String message)? onStatus,
  }) async {
    if (!await _isInstallPermissionGranted()) {
      onStatus?.call(
        'Para instalar a atualização, permita que o Detium instale '
        'aplicativos nas configurações do sistema.',
      );
      var granted = false;
      try {
        granted = await _requestInstallPermission();
      } catch (_) {
        try {
          await _openSettings();
        } catch (_) {}
      }
      if (!granted) {
        return const UpdateInstallResult.permissionDenied(
          message:
              'Permissão para instalar aplicativos não concedida. Ative '
              '"Instalar apps desconhecidos" para o Detium nas configurações '
              'do sistema e tente novamente.',
        );
      }
      onStatus?.call('Permissão concedida. Preparando a instalação…');
    }

    if (!await file.exists()) {
      return const UpdateInstallResult.failed(
        message: 'O APK baixado não foi encontrado.',
        openReleasePage: true,
      );
    }

    try {
      final verificationError = await _verifyApk(file.path);
      if (verificationError != null) {
        return UpdateInstallResult.failed(
          message: verificationError,
          openReleasePage: true,
        );
      }
    } catch (_) {
      return const UpdateInstallResult.failed(
        message: 'Não foi possível verificar a assinatura do APK baixado.',
        openReleasePage: true,
      );
    }

    try {
      final launched = await _launchInstaller(file.path);
      if (!launched) {
        return const UpdateInstallResult.failed(
          message: 'Não foi possível iniciar o instalador do Android.',
          openReleasePage: true,
        );
      }
      return const UpdateInstallResult.started(
        message:
            'O instalador do Android foi aberto. Confirme a atualização na '
            'tela do sistema.',
      );
    } catch (_) {
      return const UpdateInstallResult.failed(
        message: 'Não foi possível iniciar o instalador do Android.',
        openReleasePage: true,
      );
    }
  }

  @override
  Future<void> showNotification(AppRelease release) async {
    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('launch_background'),
      ),
    );
    final android = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      try {
        await android.requestNotificationsPermission();
      } catch (_) {}
    }
    await plugin.show(
      id: 1001,
      title: 'Atualização disponível',
      body:
          'Detium ${release.version} está disponível. Abra o app para atualizar.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'detium_updates',
          'Atualizações do Detium',
          channelDescription: 'Avisos de novas versões do Detium',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }

  static Future<String?> _defaultVerifyApk(String path) async {
    final result = await _updateChannel.invokeMapMethod<String, dynamic>(
      'verifyApk',
      <String, dynamic>{'path': path},
    );
    if (result == null) {
      return 'Não foi possível verificar o APK baixado.';
    }
    if (result['ok'] == true) return null;
    return switch (result['error']) {
      'package' => 'O APK baixado pertence a outro aplicativo.',
      'version' =>
        'O APK baixado não tem uma versão mais nova que a instalada.',
      'signature' =>
        'A assinatura do APK baixado é diferente da assinatura do Detium '
            'instalado. Por segurança a instalação foi cancelada.',
      _ => 'O arquivo baixado não é um APK válido do Detium.',
    };
  }

  static Future<bool> _defaultLaunchInstaller(String path) async {
    final result = await OpenFilex.open(
      path,
      type: 'application/vnd.android.package-archive',
    );
    return result.type == ResultType.done;
  }
}
