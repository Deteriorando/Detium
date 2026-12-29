// ignore_for_file: prefer_initializing_formals

import 'dart:io' show Platform;

import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

/// Permissão para ler os PDFs do armazenamento. Só o Android a exige.
///
/// As funções de permissão e a versão do Android podem ser injetadas para
/// testes; em produção usam `permission_handler` e `device_info_plus`.
class PdfAccess {
  const PdfAccess({
    Future<bool> Function()? isGranted,
    Future<bool> Function()? request,
    Future<int> Function()? androidSdkInt,
    Future<bool> Function()? openSettings,
  }) : _isGranted = isGranted,
       _request = request,
       _androidSdkInt = androidSdkInt,
       _openSettings = openSettings;

  final Future<bool> Function()? _isGranted;
  final Future<bool> Function()? _request;
  final Future<int> Function()? _androidSdkInt;
  final Future<bool> Function()? _openSettings;

  Future<bool> isGranted() async {
    final override = _isGranted;
    if (override != null) return override();
    if (!Platform.isAndroid) return true;
    return (await _permission()).isGranted;
  }

  Future<bool> request() async {
    final override = _request;
    if (override != null) return override();
    if (!Platform.isAndroid) return true;
    final permission = await _permission();
    return (await permission.request()).isGranted;
  }

  /// Abre as configurações do app no sistema (usado quando a permissão foi
  /// negada permanentemente ou revogada).
  Future<bool> openSettings() async {
    final override = _openSettings;
    if (override != null) return override();
    return openAppSettings();
  }

  /// No Android 11+ o acesso a todos os arquivos usa
  /// `MANAGE_EXTERNAL_STORAGE`; em versões anteriores, o armazenamento comum.
  static Permission permissionForSdk(int sdkInt) {
    return sdkInt >= 30 ? Permission.manageExternalStorage : Permission.storage;
  }

  Future<Permission> _permission() async {
    final override = _androidSdkInt;
    final sdkInt = override != null
        ? await override()
        : (await DeviceInfoPlugin().androidInfo).version.sdkInt;
    return permissionForSdk(sdkInt);
  }
}
