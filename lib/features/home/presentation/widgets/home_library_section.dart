import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../library/domain/library_document.dart';
import 'card_rail.dart';
import 'home_section.dart';
import 'library_document_card.dart';

/// Seção horizontal de documentos da biblioteca ou de favoritos.
class HomeLibrarySection extends StatelessWidget {
  const HomeLibrarySection({
    super.key,
    required this.title,
    required this.documents,
    required this.isLoading,
    required this.cornerRadius,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptyDescription,
    required this.onOpen,
    required this.onToggleFavorite,
  });

  final String title;
  final List<LibraryDocument> documents;
  final bool isLoading;
  final double cornerRadius;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptyDescription;
  final void Function(LibraryDocument document) onOpen;
  final Future<void> Function(int documentId) onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    return HomeSection(
      title: title,
      child: isLoading
          ? const HomeSectionInset(child: HomeSectionLoading())
          : documents.isEmpty
          ? HomeSectionInset(
              child: HomeEmptySection(
                icon: emptyIcon,
                title: emptyTitle,
                description: emptyDescription,
              ),
            )
          : CardRail(
              itemCount: documents.length,
              itemBuilder: (context, index) {
                final document = documents[index];
                return LibraryDocumentCard(
                  document: document,
                  cornerRadius: cornerRadius,
                  onOpen: () => onOpen(document),
                  onToggleFavorite: () {
                    unawaited(onToggleFavorite(document.id));
                  },
                );
              },
            ),
    );
  }
}
