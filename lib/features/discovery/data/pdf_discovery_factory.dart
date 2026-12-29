import '../../../core/platform/app_capabilities.dart';
import '../domain/pdf_discovery.dart';
import 'io_pdf_discovery.dart';

/// Cria o serviço de descoberta disponível na plataforma atual.
///
/// Retorna `null` quando a descoberta não é suportada (iOS e macOS nesta
/// versão).
PdfDiscovery? createPdfDiscovery() {
  if (!supportsPdfDiscovery) return null;
  return const IoPdfDiscovery();
}
