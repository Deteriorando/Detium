import 'package:material_ui/material_ui.dart';

import '../../../discovery/domain/pdf_discovery.dart';
import 'pdf_square_card.dart';

/// Cartão de um PDF encontrado nos diretórios configurados.
///
/// Adicionar à biblioteca é sempre uma ação explícita; tocar no cartão apenas
/// abre o documento.
class DiscoveredPdfCard extends StatelessWidget {
  const DiscoveredPdfCard({
    super.key,
    required this.pdf,
    required this.cornerRadius,
    required this.onOpen,
    required this.onAddToLibrary,
  });

  final DiscoveredPdf pdf;
  final double cornerRadius;
  final VoidCallback onOpen;
  final VoidCallback onAddToLibrary;

  @override
  Widget build(BuildContext context) {
    return PdfSquareCard(
      name: pdf.name,
      subtitle: pdf.path,
      cornerRadius: cornerRadius,
      onTap: onOpen,
      action: IconButton(
        tooltip: 'Adicionar à biblioteca',
        iconSize: 20,
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints.tightFor(width: 34, height: 34),
        icon: const Icon(Icons.add_circle_outline),
        onPressed: onAddToLibrary,
      ),
    );
  }
}
