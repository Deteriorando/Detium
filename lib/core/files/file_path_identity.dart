import 'dart:io' show Platform;

import 'package:path/path.dart' as p;

/// Normaliza um caminho de arquivo para comparação de identidade por caminho.
///
/// No Windows os separadores são padronizados para `\` e a comparação ignora
/// maiúsculas/minúsculas; em POSIX o caminho é normalizado preservando caixa.
/// O caminho normalizado nunca é usado como identidade permanente do conteúdo,
/// apenas como primeira verificação de duplicidade.
String normalizeFilePath(String path, {bool? windowsStyle}) {
  final windows = windowsStyle ?? Platform.isWindows;
  if (windows) {
    final unified = path.replaceAll('/', r'\');
    return p.windows.normalize(unified).toLowerCase();
  }
  return p.posix.normalize(path.replaceAll(r'\', '/'));
}

/// Extrai o nome do arquivo aceitando separadores POSIX e Windows.
String fileNameOfPath(String path) {
  final normalized = path.replaceAll(r'\', '/');
  final index = normalized.lastIndexOf('/');
  return index < 0 ? normalized : normalized.substring(index + 1);
}
