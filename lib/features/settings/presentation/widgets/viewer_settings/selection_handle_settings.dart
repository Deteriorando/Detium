import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../domain/app_settings.dart';
import '../../../domain/settings_controller.dart';
import '../settings_section.dart';

/// Opções de formato das alças/indicadores de seleção de texto.
///
/// Fica sempre disponível no mobile (seleção avançada obrigatória) e aparece
/// no desktop quando a seleção avançada está ativa.
class SelectionHandleSettings extends StatelessWidget {
  const SelectionHandleSettings({super.key, required this.controller});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    final theme = Theme.of(context);
    return SettingsSection(
      title: 'Alças de seleção de texto',
      description:
          'Personaliza os indicadores usados para ajustar a seleção de '
          'texto.',
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<SelectionHandleShape>(
                key: const ValueKey('selection-handle-shape'),
                showSelectedIcon: false,
                segments: [
                  for (final shape in SelectionHandleShape.values)
                    ButtonSegment(
                      value: shape,
                      label: Text(
                        shape.label,
                        key: ValueKey('selection-handle-${shape.name}'),
                      ),
                    ),
                ],
                selected: {settings.selectionHandleShape},
                onSelectionChanged: (selection) {
                  unawaited(
                    controller.setSelectionHandleShape(selection.first),
                  );
                },
              ),
              const SizedBox(height: 8),
              Text(
                'O formato circular é o padrão.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
