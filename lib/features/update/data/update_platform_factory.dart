import 'dart:io';

import '../domain/update_platform.dart';
import 'android_update_platform.dart';
import 'linux_update_platform.dart';
import 'windows_update_platform.dart';

/// Escolhe a implementação de atualização da plataforma atual.
///
/// Retorna `null` em sistemas não suportados (iOS, macOS, web).
UpdatePlatform? createUpdatePlatform() {
  if (Platform.isAndroid) return AndroidUpdatePlatform();
  if (Platform.isLinux) return LinuxUpdatePlatform();
  if (Platform.isWindows) return WindowsUpdatePlatform();
  return null;
}
