import 'dart:typed_data';

/// Em plataformas sem DOM não existe blob URL: retorna `null` para o chamador
/// usar o fallback em bytes.
String? createPdfBlobUrl(Uint8List bytes) => null;

void revokePdfBlobUrl(String url) {}
