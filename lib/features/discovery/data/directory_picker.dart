import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

/// Abre o seletor de pastas para configurar diretórios de descoberta.
Future<String?> pickDiscoveryDirectory() async {
  try {
    final directory = await FilePicker.pickDirectory(
      dialogTitle: 'Escolher diretório para pesquisar PDFs',
    );
    if (directory == null) return null;
    if (directory.scheme == 'file') return directory.toFilePath();
    return directory.path.isNotEmpty ? directory.path : directory.toString();
  } catch (error) {
    debugPrint('Erro ao selecionar diretório: $error');
    return null;
  }
}
