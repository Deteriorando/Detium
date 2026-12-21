import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../domain/app_settings.dart';
import '../../../../domain/settings_controller.dart';
import '../../settings_section.dart';

class AppearanceSettings extends StatelessWidget {
  const AppearanceSettings({super.key, required this.controller});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    final theme = Theme.of(context);

    return SettingsSection(
      title: 'Aparência',
      description: 'O tema e a cor de destaque valem para todo o aplicativo.',
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Tema', style: theme.textTheme.titleSmall),
              const SizedBox(height: 10),
              SegmentedButton<AppThemeMode>(
                key: const ValueKey('theme-mode-selector'),
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: AppThemeMode.system,
                    label: Text('Sistema'),
                    icon: Icon(Icons.brightness_auto_outlined),
                  ),
                  ButtonSegment(
                    value: AppThemeMode.light,
                    label: Text('Claro'),
                    icon: Icon(Icons.light_mode_outlined),
                  ),
                  ButtonSegment(
                    value: AppThemeMode.dark,
                    label: Text('Escuro'),
                    icon: Icon(Icons.dark_mode_outlined),
                  ),
                ],
                selected: {settings.themeMode},
                onSelectionChanged: (selection) {
                  unawaited(controller.setThemeMode(selection.first));
                },
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Cor de destaque', style: theme.textTheme.titleSmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final color in AppAccentColor.values)
                    ChoiceChip(
                      key: ValueKey('accent-${color.name}'),
                      avatar: CircleAvatar(backgroundColor: Color(color.argb)),
                      label: Text(color.label),
                      selected: settings.accentColor == color,
                      onSelected: (_) {
                        unawaited(controller.setAccentColor(color));
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
