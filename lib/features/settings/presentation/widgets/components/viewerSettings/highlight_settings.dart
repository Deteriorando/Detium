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
      description: 'Cor usada nas novas marcações livres feitas no leitor.',
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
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
      ],
    );
  }
}
