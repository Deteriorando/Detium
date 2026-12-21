import 'dart:async';

import 'package:detium/features/settings/domain/settings_controller.dart';
import 'package:detium/features/settings/presentation/widgets/settings_section.dart';
import 'package:material_ui/material_ui.dart';
import 'package:detium/features/settings/domain/app_settings.dart';

class TransparencySettings extends StatelessWidget {
  final SettingsController controller;

  const TransparencySettings({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;

    return SettingsSection(
      title: 'Transparência dos componentes',
      description:
          'Deixe o fundo das barras e painéis flutuantes mais '
          'translúcido para ver o PDF por trás.',
      children: [
        SwitchListTile(
          key: const ValueKey('transparency-use-global'),
          title: const Text('Usar transparência global'),
          subtitle: const Text(
            'Aplica o mesmo valor a todos os componentes. '
            'Desative para ajustar cada um separadamente.',
          ),
          value: settings.transparencyUseGlobal,
          onChanged: (value) {
            unawaited(controller.setTransparencyUseGlobal(value));
          },
        ),
        const Divider(height: 1),
        if (settings.transparencyUseGlobal)
          _TransparencySlider(
            key: const ValueKey('transparency-global'),
            label: 'Todos os componentes',
            value: settings.globalTransparency,
            onChanged: (value) {
              unawaited(controller.setGlobalTransparency(value));
            },
          )
        else
          for (final component in TransparentComponent.values) ...[
            if (component != TransparentComponent.values.first)
              const Divider(height: 1),
            _TransparencySlider(
              key: ValueKey('transparency-${component.name}'),
              label: component.label,
              value: settings.localTransparency(component),
              onChanged: (value) {
                unawaited(
                  controller.setComponentTransparency(component, value),
                );
              },
            ),
          ],
      ],
    );
  }
}

/// Slider de transparência (0% a 90%, passo de 5%) com o valor em destaque.
class _TransparencySlider extends StatelessWidget {
  const _TransparencySlider({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final percent = '${(value * 100).round()}%';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: theme.textTheme.titleSmall)),
              Text(percent, style: theme.textTheme.labelLarge),
            ],
          ),
          Slider(
            value: value.clamp(
              AppSettings.minTransparency,
              AppSettings.maxTransparency,
            ),
            min: AppSettings.minTransparency,
            max: AppSettings.maxTransparency,
            divisions:
                ((AppSettings.maxTransparency - AppSettings.minTransparency) /
                        AppSettings.transparencyStep)
                    .round(),
            label: percent,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
