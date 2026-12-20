import 'dart:io';

/// Escreve [content] em [file] de forma atômica.
///
/// O conteúdo é gravado primeiro em um arquivo temporário na mesma pasta e só
/// então renomeado sobre o destino. Se a gravação falhar, o arquivo original
/// permanece intacto e o temporário é removido.
Future<void> writeFileAtomically(File file, String content) async {
  await file.parent.create(recursive: true);
  final temp = File('${file.path}.tmp');
  try {
    await temp.writeAsString(content, flush: true);
    await temp.rename(file.path);
  } catch (_) {
    try {
      if (await temp.exists()) await temp.delete();
    } catch (_) {
      // Mantém a exceção original.
    }
    rethrow;
  }
}
