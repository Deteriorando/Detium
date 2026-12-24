import 'dart:async';

import 'package:detium/features/settings/domain/app_settings.dart';
import 'package:detium/features/settings/domain/settings_controller.dart';
import 'package:detium/features/settings/presentation/widgets/settings_section.dart';
import 'package:material_ui/material_ui.dart';

class HighlightSettings extends StatelessWidget {
  final SettingsController controller;

  const HighlightSettings({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    return SettingsSection(
      title: 'Marca-texto',
      description:
          'Cor padrão das marcações. Ative a escolha manual para definir '
          'a cor antes de concluir cada marcação feita a partir da seleção.',
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final color in ViewerHighlightColor.values)
                ChoiceChip(
                  key: ValueKey('highlight-${color.name}'),
                  avatar: CircleAvatar(backgroundColor: Color(color.argb)),
                  label: Text(color.label),
                  selected: settings.viewerHighlightColor == color,
                  onSelected: (_) {
                    unawaited(controller.setViewerHighlightColor(color));
                  },
                ),
            ],
          ),
        ),
        SwitchListTile(
          key: const ValueKey('viewer-choose-color-before-marking'),
          title: const Text('Escolher cor antes de marcar'),
          subtitle: const Text(
            'Apresenta as opções de cores antes de concluir cada marcação.',
          ),
          value: settings.viewerChooseColorBeforeMarking,
          onChanged: (value) {
            unawaited(controller.setViewerChooseColorBeforeMarking(value));
          },
        ),
      ],
    );
  }
}
