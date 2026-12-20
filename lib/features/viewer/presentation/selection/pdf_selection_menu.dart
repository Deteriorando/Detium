import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

/// Monta o menu de contexto em pt-BR para a seleção de texto.
///
/// Em PDFs sem permissão de cópia o item "Copiar" é omitido.
///
/// O widget raiz precisa continuar sendo um [Align]: o pdfrx usa esse tipo para
/// posicionar o menu. O painel em si fica compacto para que cliques fora dele
/// continuem chegando ao visualizador e fechem o menu.
Widget? buildPdfSelectionContextMenu(
  BuildContext context,
  PdfViewerContextMenuBuilderParams params, {
  required VoidCallback onCopy,
  required VoidCallback onSelectAll,
  VoidCallback? onAnnotate,
  VoidCallback? onMark,
  ValueChanged<int>? onPointerDown,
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

  const screenPadding = 8.0;
  final paddingAbove = MediaQuery.paddingOf(context).top + screenPadding;
  return Align(
    alignment: Alignment.topLeft,
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        screenPadding,
        paddingAbove,
        screenPadding,
        screenPadding,
      ),
      child: CustomSingleChildLayout(
        delegate: DesktopTextSelectionToolbarLayoutDelegate(
          anchor: params.anchorA - Offset(screenPadding, paddingAbove),
        ),
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) => onPointerDown?.call(event.pointer),
          child: SizedBox(
            width: 222,
            child: Material(
              borderRadius: const BorderRadius.all(Radius.circular(7)),
              clipBehavior: Clip.antiAlias,
              elevation: 1,
              type: MaterialType.card,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final item in items)
                    DesktopTextSelectionToolbarButton.text(
                      context: context,
                      onPressed: item.onPressed,
                      text: item.label ?? '',
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
