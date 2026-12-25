import 'dart:io';

import 'package:local_notifier/local_notifier.dart';

import '../domain/app_release.dart';
import '../domain/update_platform.dart';

/// Atualização no Linux pela substituição da AppImage em execução.
class LinuxUpdatePlatform extends UpdatePlatform {
  LinuxUpdatePlatform({
    Map<String, String>? environment,
    String? architecture,
    Future<ProcessResult> Function(String executable, List<String> arguments)?
    runProcess,
  }) : _environment = environment ?? Platform.environment,
       _architecture = architecture ?? _detectArchitecture(),
       _runProcess = runProcess ?? Process.run;

  static const Set<String> _appImageVariables = <String>{
    'APPIMAGE',
    'APPDIR',
    'ARGV0',
    'OWD',
  };

  final Map<String, String> _environment;
  final String _architecture;
  final Future<ProcessResult> Function(
    String executable,
    List<String> arguments,
  )
  _runProcess;

  @override
  bool matches(String assetName) =>
      assetName.startsWith('Detium-') && assetName.endsWith('-x86_64.AppImage');

  String? get _currentAppImage {
    final value = _environment['APPIMAGE']?.trim();
    if (value == null || value.isEmpty) return null;
    return value;
  }

  @override
  Future<Directory> downloadDirectory() async {
    final current = _currentAppImage;
    if (current == null) {
      throw const UpdateUnsupportedException(
        'A atualização automática só está disponível quando o Detium é '
        'executado como AppImage.',
      );
    }
    if (_architecture != 'x86_64') {
      throw UpdateUnsupportedException(
        'A atualização automática está disponível apenas para x86_64 '
        '(arquitetura atual: $_architecture).',
      );
    }
    final directory = File(current).parent;
    if (!await directory.exists()) {
      throw const UpdateUnsupportedException(
        'A pasta da AppImage em execução não existe.',
      );
    }
    final probe = File(
      '${directory.path}${Platform.pathSeparator}.detium-update-probe-$pid',
    );
    try {
      await probe.writeAsString('', flush: true);
      await probe.delete();
    } catch (_) {
      throw const UpdateUnsupportedException(
        'A pasta da AppImage não tem permissão de escrita.',
      );
    }
    return directory;
  }

  @override
  Future<UpdateInstallResult> install(
    File file,
    AppRelease release, {
    void Function(String message)? onStatus,
  }) async {
    final current = _currentAppImage;
    if (current == null) {
      return const UpdateInstallResult.failed(
        message:
            'A atualização automática só está disponível quando o Detium é '
            'executado como AppImage.',
        openReleasePage: true,
      );
    }
    try {
      onStatus?.call('Preparando a nova AppImage…');
      final chmod = await _runProcess('chmod', <String>['+x', file.path]);
      if (chmod.exitCode != 0) {
        return const UpdateInstallResult.failed(
          message:
              'Não foi possível dar permissão de execução à nova AppImage.',
          openReleasePage: true,
        );
      }
      await file.rename(current);
      return const UpdateInstallResult.restartRequired(
        message: 'A nova versão foi baixada. Reinicie o Detium para usá-la.',
      );
    } catch (_) {
      return const UpdateInstallResult.failed(
        message: 'Não foi possível substituir a AppImage em execução.',
        openReleasePage: true,
      );
    }
  }

  @override
  Future<void> restart() async {
    final current = _currentAppImage;
    if (current == null) {
      throw const UpdateUnsupportedException(
        'Não foi possível identificar a AppImage em execução.',
      );
    }
    final environment = Map<String, String>.of(_environment)
      ..removeWhere((key, _) => _appImageVariables.contains(key));
    await Process.start(
      current,
      const <String>[],
      environment: environment,
      includeParentEnvironment: false,
      mode: ProcessStartMode.detached,
    );
    exit(0);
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

  static String _detectArchitecture() {
    final match = RegExp(r'on "linux_([^"]+)"').firstMatch(Platform.version);
    final raw = match?.group(1)?.toLowerCase() ?? '';
    if (raw == 'x64' || raw == 'x86_64') return 'x86_64';
    return raw;
  }
}
