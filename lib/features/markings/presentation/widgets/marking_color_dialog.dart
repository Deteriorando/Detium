import 'package:material_ui/material_ui.dart';

import '../../domain/marking.dart';

/// Mostra as opções de cor para uma marcação convencional antes de concluí-la.
///
/// Retorna `null` quando o usuário cancela ou fecha o diálogo.
Future<MarkingColor?> showMarkingColorDialog(
  BuildContext context, {
  MarkingColor? initialColor,
}) {
  return showDialog<MarkingColor>(
    context: context,
    builder: (context) => _MarkingColorDialog(initialColor: initialColor),
  );
}

class _MarkingColorDialog extends StatelessWidget {
  const _MarkingColorDialog({this.initialColor});

  final MarkingColor? initialColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      key: const ValueKey('marking-color-dialog'),
      title: const Text('Escolher cor da marcação'),
      content: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final color in MarkingColor.values)
            ChoiceChip(
              key: ValueKey('marking-color-${color.name}'),
              avatar: CircleAvatar(backgroundColor: Color(color.argb)),
              label: Text(color.label),
              selected: initialColor == color,
              onSelected: (_) => Navigator.of(context).pop(color),
            ),
        ],
      ),
      actions: [
        TextButton(
          key: const ValueKey('marking-color-cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Cancelar', style: theme.textTheme.labelLarge),
        ),
      ],
    );
  }
}
