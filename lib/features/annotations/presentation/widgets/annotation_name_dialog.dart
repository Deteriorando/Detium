import 'package:material_ui/material_ui.dart';

import '../../../markings/domain/marking.dart';

/// Dados escolhidos no diálogo de criação/edição de anotação.
class AnnotationDraft {
  const AnnotationDraft({
    required this.name,
    required this.description,
    required this.color,
  });

  final String name;
  final String description;
  final MarkingColor color;
}

/// Diálogo para criar ou editar uma anotação.
///
/// Mostra o trecho selecionado, a página e permite definir título, descrição
/// e cor da marcação vinculada. Na edição, parte dos valores atuais.
class AnnotationNameDialog extends StatefulWidget {
  const AnnotationNameDialog({
    super.key,
    required this.selectedText,
    required this.pageNumber,
    this.initialName = '',
    this.initialDescription = '',
    this.initialColor = MarkingColor.yellow,
    this.isEditing = false,
  });

  final String selectedText;
  final int pageNumber;
  final String initialName;
  final String initialDescription;
  final MarkingColor initialColor;
  final bool isEditing;

  @override
  State<AnnotationNameDialog> createState() => _AnnotationNameDialogState();
}

class _AnnotationNameDialogState extends State<AnnotationNameDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late MarkingColor _color;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _descriptionController = TextEditingController(
      text: widget.initialDescription,
    );
    _color = widget.initialColor;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _errorText = 'Informe um título para a anotação.');
      return;
    }
    Navigator.of(context).pop(
      AnnotationDraft(
        name: name,
        description: _descriptionController.text.trim(),
        color: _color,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(widget.isEditing ? 'Editar anotação' : 'Nova anotação'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const ValueKey('annotation-name-field'),
                controller: _nameController,
                autofocus: true,
                maxLength: 80,
                textInputAction: TextInputAction.next,
                onChanged: (_) {
                  if (_errorText != null) setState(() => _errorText = null);
                },
                decoration: InputDecoration(
                  labelText: 'Título da anotação',
                  hintText: 'Ex.: Definição de entropia',
                  errorText: _errorText,
                ),
              ),
              TextField(
                key: const ValueKey('annotation-description-field'),
                controller: _descriptionController,
                maxLength: 500,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Descrição (opcional)',
                  hintText: 'Ex.: Observações sobre o trecho selecionado',
                ),
              ),
              const SizedBox(height: 4),
              Text('Cor da marcação', style: theme.textTheme.labelLarge),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final color in MarkingColor.values)
                    ChoiceChip(
                      key: ValueKey('annotation-color-${color.name}'),
                      avatar: CircleAvatar(
                        backgroundColor: Color(color.argb | 0xFF000000),
                      ),
                      label: Text(color.label),
                      selected: _color == color,
                      onSelected: (_) => setState(() => _color = color),
                    ),
                ],
              ),
              const SizedBox(height: 12),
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
