import 'package:pdfrx/pdfrx.dart';

/// Trecho de marcação que o renderizador deve pintar sobre uma página.
///
/// O `viewer` não conhece a feature `markings`: o app converte as marcações
/// persistidas para este contrato genérico antes de entregá-las ao
/// `PdfRenderView`.
class MarkingOverlaySpan {
  const MarkingOverlaySpan({
    required this.page,
    required this.rects,
    required this.colorArgb,
  });

  /// Página do PDF (1-based).
  final int page;

  /// Retângulos em coordenadas da página PDF.
  final List<PdfRect> rects;

  /// Cor ARGB usada no desenho.
  final int colorArgb;
}

/// Devolve as marcações de um documento para o renderizador.
typedef MarkingOverlayBuilder = List<MarkingOverlaySpan> Function(
  String documentPath,
);
