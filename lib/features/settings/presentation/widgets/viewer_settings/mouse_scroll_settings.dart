import 'dart:async';

import 'package:detium/features/settings/domain/app_settings.dart';
import 'package:detium/features/settings/domain/settings_controller.dart';
import 'package:detium/features/settings/presentation/widgets/settings_section.dart';
import 'package:material_ui/material_ui.dart';

class MouseScrollSettings extends StatelessWidget {
  final SettingsController controller;

  const MouseScrollSettings({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    final theme = Theme.of(context);

    return SettingsSection(
      title: 'Rolagem com o mouse',
      description:
          'A roda do mouse usa rolagem animada e suave. Ajuste '
          'quanto a página avança a cada movimento.',
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Distância por rolagem',
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  Text(
                    '${(settings.viewerMouseScrollAmount * 100).round()}%',
                    key: const ValueKey('viewer-mouse-scroll-value'),
                    style: theme.textTheme.labelLarge,
                  ),
                ],
              ),
              Slider(
                key: const ValueKey('viewer-mouse-scroll-slider'),
                value: settings.viewerMouseScrollAmount,
                min: AppSettings.minViewerMouseScrollAmount,
                max: AppSettings.maxViewerMouseScrollAmount,
                divisions: 9,
                label: '${(settings.viewerMouseScrollAmount * 100).round()}%',
                onChanged: (value) {
                  unawaited(controller.setViewerMouseScrollAmount(value));
                },
              ),
              Text(
                'Valores maiores percorrem mais conteúdo por '
                'clique da roda; 40% é o padrão (cerca de 6× mais '
                'rápido que o padrão do pdfrx).',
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
