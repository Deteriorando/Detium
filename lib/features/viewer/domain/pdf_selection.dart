import 'dart:typed_data';

/// Resultado da escolha/validação de um PDF antes de entrar no leitor.
sealed class PdfSelectionResult {
  const PdfSelectionResult();
}

/// O usuário cancelou o seletor de arquivos.
class PdfSelectionCancelled extends PdfSelectionResult {
  const PdfSelectionCancelled();
}

/// O arquivo não passou nas verificações de abertura.
class PdfSelectionFailure extends PdfSelectionResult {
  const PdfSelectionFailure(this.message);

  final String message;
}

/// PDF validado, pronto para ser carregado pelo visualizador.
///
/// No desktop/mobile usa [path]; na web usa [bytes].
class PdfSelectionSuccess extends PdfSelectionResult {
  const PdfSelectionSuccess({required this.name, this.path, this.bytes})
    : assert(path != null || bytes != null);

  final String name;
  final String? path;
  final Uint8List? bytes;
}

/// Função que abre o seletor e devolve um PDF já validado.
typedef PdfPicker = Future<PdfSelectionResult> Function();
