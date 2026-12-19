import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

/// Monta o menu de contexto em pt-BR para a seleção de texto.
///
/// Em PDFs sem permissão de cópia o item "Copiar" é omitido.
Widget? buildPdfSelectionContextMenu(
  PdfViewerContextMenuBuilderParams params, {
  required VoidCallback onCopy,
  required VoidCallback onSelectAll,
  VoidCallback? onAnnotate,
  VoidCallback? onMark,
}) {
  final delegate = params.textSelectionDelegate;
  final items = <ContextMenuButtonItem>[
    if (onMark != null &&
        params.isTextSelectionEnabled &&
        delegate.hasSelectedText)
      ContextMenuButtonItem(
        label: 'Marcar',
        onPressed: () {
          params.dismissContextMenu();
          onMark();
        },
      ),
    if (onAnnotate != null &&
        params.isTextSelectionEnabled &&
        delegate.hasSelectedText)
      ContextMenuButtonItem(
        label: 'Anotar',
        onPressed: () {
          params.dismissContextMenu();
          onAnnotate();
        },
      ),
    if (params.isTextSelectionEnabled &&
        delegate.hasSelectedText &&
        delegate.isCopyAllowed)
      ContextMenuButtonItem(
        type: ContextMenuButtonType.copy,
        label: 'Copiar',
        onPressed: () {
          params.dismissContextMenu();
          onCopy();
        },
      ),
    if (params.isTextSelectionEnabled && !delegate.isSelectingAllText)
      ContextMenuButtonItem(
        type: ContextMenuButtonType.selectAll,
        label: 'Selecionar tudo',
        onPressed: () {
          params.dismissContextMenu();
          onSelectAll();
        },
      ),
  ];
  if (items.isEmpty) return null;
  return Align(
    alignment: Alignment.topLeft,
    child: AdaptiveTextSelectionToolbar.buttonItems(
      anchors: TextSelectionToolbarAnchors(
        primaryAnchor: params.anchorA,
        secondaryAnchor: params.anchorB,
      ),
      buttonItems: items,
    ),
  );
}
