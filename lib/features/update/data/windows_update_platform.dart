import 'dart:io';

import 'package:local_notifier/local_notifier.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/app_release.dart';
import '../domain/update_platform.dart';

/// Atualização no Windows por um instalador Inno Setup portátil por usuário.
class WindowsUpdatePlatform extends UpdatePlatform {
  WindowsUpdatePlatform({
    Future<Directory> Function()? tempDirectoryProvider,
    Future<Process> Function(String executable, List<String> arguments)?
    startProcess,
    void Function(int exitCode)? exitApp,
  }) : _tempDirectoryProvider = tempDirectoryProvider ?? getTemporaryDirectory,
       _startProcess =
           startProcess ??
           ((executable, arguments) => Process.start(
             executable,
             arguments,
             mode: ProcessStartMode.detached,
           )),
       _exitApp = exitApp ?? exit;

  final Future<Directory> Function() _tempDirectoryProvider;
  final Future<Process> Function(String executable, List<String> arguments)
  _startProcess;
  final void Function(int exitCode) _exitApp;

  @override
  bool matches(String assetName) =>
      assetName.startsWith('Detium-') &&
      assetName.endsWith('-windows-setup.exe');

  @override
  bool get requiresInstallConfirmation => true;

  @override
  Future<Directory> downloadDirectory() async {
    final temp = await _tempDirectoryProvider();
    final directory = Directory(p.join(temp.path, 'detium-update'));
    await directory.create(recursive: true);
    return directory;
  }

  @override
  Future<UpdateInstallResult> install(
    File file,
    AppRelease release, {
    void Function(String message)? onStatus,
  }) async {
    if (!await file.exists()) {
      return const UpdateInstallResult.failed(
        message: 'O instalador baixado não foi encontrado.',
        openReleasePage: true,
      );
    }
    try {
      onStatus?.call('Iniciando o instalador…');
      await _startProcess(file.path, const <String>[]);
      _exitApp(0);
      return const UpdateInstallResult.started(
        message: 'Instalador iniciado. O Detium será fechado.',
      );
    } catch (_) {
      return const UpdateInstallResult.failed(
        message: 'Não foi possível iniciar o instalador da atualização.',
        openReleasePage: true,
      );
    }
  }

  @override
  Future<void> showNotification(AppRelease release) async {
    await localNotifier.setup(appName: 'Detium');
    final notification = LocalNotification(
      title: 'Atualização disponível',
      body:
          'Detium ${release.version} está disponível. Abra o app para atualizar.',
    );
    await notification.show();
  }
}
