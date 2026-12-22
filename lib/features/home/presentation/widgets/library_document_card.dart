import 'package:material_ui/material_ui.dart';

import '../../../library/domain/library_document.dart';
import 'pdf_square_card.dart';

/// Cartão de documento da biblioteca, com botão de favorito.
class LibraryDocumentCard extends StatelessWidget {
  const LibraryDocumentCard({
    super.key,
    required this.document,
    required this.cornerRadius,
    required this.onOpen,
    required this.onToggleFavorite,
  });

  final LibraryDocument document;
  final double cornerRadius;
  final VoidCallback onOpen;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    return PdfSquareCard(
      name: document.name,
      subtitle: document.path,
      cornerRadius: cornerRadius,
      onTap: onOpen,
      action: IconButton(
        tooltip: document.isFavorite
            ? 'Remover dos favoritos'
            : 'Adicionar aos favoritos',
        iconSize: 20,
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints.tightFor(width: 34, height: 34),
        icon: Icon(
          document.isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
        ),
        onPressed: onToggleFavorite,
      ),
    );
  }
}
