import 'package:material_ui/material_ui.dart';

/// Diálogo para nomear a anotação antes de salvar o texto selecionado.
class AnnotationNameDialog extends StatefulWidget {
  const AnnotationNameDialog({
    super.key,
    required this.selectedText,
    required this.pageNumber,
  });

  final String selectedText;
  final int pageNumber;

  @override
  State<AnnotationNameDialog> createState() => _AnnotationNameDialogState();
}

class _AnnotationNameDialogState extends State<AnnotationNameDialog> {
  final TextEditingController _nameController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _errorText = 'Informe um nome para a anotação.');
      return;
    }
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Nova anotação'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const ValueKey('annotation-name-field'),
              controller: _nameController,
              autofocus: true,
              maxLength: 80,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _save(),
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
              decoration: InputDecoration(
                labelText: 'Nome da anotação',
                hintText: 'Ex.: Definição de entropia',
                errorText: _errorText,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Trecho selecionado — página ${widget.pageNumber}',
              style: theme.textTheme.labelMedium,
            ),
            const SizedBox(height: 6),
            Container(
              constraints: const BoxConstraints(maxHeight: 140),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.5,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                widget.selectedText,
                maxLines: 5,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _save, child: const Text('Salvar')),
      ],
    );
  }
}
