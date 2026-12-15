import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart';

/// Cria um blob URL para o PDF, evitando manter uma cópia em bytes no heap
/// Dart depois que o navegador assume o arquivo.
String? createPdfBlobUrl(Uint8List bytes) {
  final blob = Blob(
    <JSAny>[bytes.toJS].toJS,
    BlobPropertyBag(type: 'application/pdf'),
  );
  return URL.createObjectURL(blob);
}

void revokePdfBlobUrl(String url) {
  URL.revokeObjectURL(url);
}
