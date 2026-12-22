import 'package:flutter/gestures.dart'
    show
        GestureBinding,
        PointerCancelEvent,
        PointerDeviceKind,
        PointerDownEvent,
        PointerEvent,
        PointerMoveEvent,
        PointerUpEvent,
        kPrecisePointerHitSlop,
        kTouchSlop;
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../widgets/overlay_blur.dart';

part 'selection_context_menu_panel.dart';

/// Monta o menu de contexto em pt-BR para a seleção de texto.
///
/// Em PDFs sem permissão de cópia o item "Copiar" é omitido.
///
/// O widget raiz precisa continuar sendo um [Align]: o pdfrx usa esse tipo para
/// posicionar o menu. O painel em si fica compacto para que cliques fora dele
/// continuem chegando ao visualizador e fechem o menu.
///
/// A posição segue a opção [followPdf]: quando verdadeira, o menu acompanha o
/// ponto do documento ao rolar/arrastar; quando falsa, a âncora fica congelada
/// na tela por sessão ([sessionId]). Nos dois modos ele ignora arrastos e só
/// fecha com um clique fora, ao escolher uma ação ou com `Esc`.
Widget? buildPdfSelectionContextMenu(
  BuildContext context,
  PdfViewerContextMenuBuilderParams params, {
  required VoidCallback onCopy,
  required VoidCallback onSelectAll,
  VoidCallback? onAnnotate,
  VoidCallback? onMark,
  ValueChanged<int>? onPointerDown,
  int sessionId = 0,
  bool followPdf = false,
  double opacity = 1.0,
  double blur = 0.0,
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
    key: ValueKey('selection-context-menu-root-$sessionId'),
    alignment: Alignment.topLeft,
    child: _SelectionContextMenuPanel(
      initialAnchor: params.anchorA,
      paddingAbove: paddingAbove,
      onDismiss: params.dismissContextMenu,
      onPointerDown: onPointerDown,
      followPdf: followPdf,
      opacity: opacity,
      blur: blur,
      children: children,
    ),
  );
}
