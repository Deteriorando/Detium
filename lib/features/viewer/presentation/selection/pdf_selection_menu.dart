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
  final annotationItems = <_ContextMenuAction>[
    if (onMark != null &&
        params.isTextSelectionEnabled &&
        delegate.hasSelectedText)
      _ContextMenuAction(
        label: 'Marcar',
        icon: Icons.highlight_alt_rounded,
        onPressed: () {
          params.dismissContextMenu();
          onMark();
        },
      ),
    if (onAnnotate != null &&
        params.isTextSelectionEnabled &&
        delegate.hasSelectedText)
      _ContextMenuAction(
        label: 'Anotar',
        icon: Icons.note_add_outlined,
        onPressed: () {
          params.dismissContextMenu();
          onAnnotate();
        },
      ),
  ];
  final clipboardItems = <_ContextMenuAction>[
    if (params.isTextSelectionEnabled &&
        delegate.hasSelectedText &&
        delegate.isCopyAllowed)
      _ContextMenuAction(
        label: 'Copiar',
        icon: Icons.copy_rounded,
        onPressed: () {
          params.dismissContextMenu();
          onCopy();
        },
      ),
    if (params.isTextSelectionEnabled && !delegate.isSelectingAllText)
      _ContextMenuAction(
        label: 'Selecionar tudo',
        icon: Icons.select_all_rounded,
        onPressed: () {
          params.dismissContextMenu();
          onSelectAll();
        },
      ),
  ];
  final groups = [
    if (annotationItems.isNotEmpty) annotationItems,
    if (clipboardItems.isNotEmpty) clipboardItems,
  ];
  if (groups.isEmpty) return null;

  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  const screenPadding = 8.0;
  final paddingAbove = MediaQuery.paddingOf(context).top + screenPadding;

  final children = <Widget>[];
  for (var groupIndex = 0; groupIndex < groups.length; groupIndex++) {
    if (groupIndex > 0) {
      children.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Divider(
            key: const ValueKey('selection-context-menu-divider'),
            height: 1,
            thickness: 1,
            indent: 12,
            endIndent: 12,
            color: colors.outlineVariant,
          ),
        ),
      );
    }
    for (final item in groups[groupIndex]) {
      children.add(
        _SelectionContextMenuButton(
          label: item.label,
          icon: item.icon,
          onPressed: item.onPressed,
        ),
      );
    }
  }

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
            width: 272,
            child: Material(
              key: const ValueKey('selection-context-menu'),
              color: colors.surfaceContainerHigh,
              elevation: 8,
              shadowColor: colors.shadow.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(14),
              clipBehavior: Clip.antiAlias,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _ContextMenuAction {
  const _ContextMenuAction({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
}

class _SelectionContextMenuButton extends StatelessWidget {
  const _SelectionContextMenuButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: InkWell(
        key: ValueKey('selection-context-menu-$label'),
        borderRadius: BorderRadius.circular(10),
        onTap: onPressed,
        hoverColor: colors.onSurface.withValues(alpha: 0.08),
        splashColor: colors.primary.withValues(alpha: 0.18),
        highlightColor: colors.onSurface.withValues(alpha: 0.06),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Icon(icon, size: 20, color: colors.onSurfaceVariant),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
