import 'dart:io' show Platform;

/// `true` quando a descoberta de PDFs está disponível na plataforma atual
/// (Android, Linux e Windows nesta versão).
///
/// Ponto único de capacidade para que a UI e os serviços não espalhem
/// verificações de sistema operacional.
bool get supportsPdfDiscovery =>
    Platform.isAndroid || Platform.isLinux || Platform.isWindows;
