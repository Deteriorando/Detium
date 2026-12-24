import 'package:material_ui/material_ui.dart';

/// Pergunta se todas as marcações do documento atual devem ser removidas.
///
/// Retorna `true` somente quando o usuário confirma a operação destrutiva.
Future<bool> showClearMarkingsConfirmationDialog(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      key: const ValueKey('clear-markings-dialog'),
      title: const Text('Limpar todas as marcações?'),
      content: const Text(
        'Todas as marcações deste documento serão removidas. '
        'As anotações, os destaques delas e as marcações de outros documentos '
        'serão preservados.',
      ),
      actions: [
        TextButton(
          key: const ValueKey('clear-markings-cancel'),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const ValueKey('clear-markings-confirm'),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Limpar todas'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
