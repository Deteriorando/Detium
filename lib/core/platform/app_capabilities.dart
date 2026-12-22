import 'dart:io' show Platform;

import 'app_platform.dart';

/// `true` quando a descoberta automática de PDFs está disponível na
/// plataforma atual (Linux e Windows nesta versão).
///
/// Ponto único de capacidade para que a UI e os serviços não espalhem
/// verificações de sistema operacional.
bool get supportsPdfDiscovery {
  if (currentAppPlatformFamily != AppPlatformFamily.desktop) return false;
  return Platform.isLinux || Platform.isWindows;
}
