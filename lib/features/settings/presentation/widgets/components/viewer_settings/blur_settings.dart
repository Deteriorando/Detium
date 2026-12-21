import 'dart:async';

import 'package:detium/features/settings/domain/app_settings.dart';
import 'package:detium/features/settings/domain/settings_controller.dart';
import 'package:detium/features/settings/presentation/widgets/settings_section.dart';
import 'package:material_ui/material_ui.dart';

/// Ajustes de desfoque de fundo (blur) por componente flutuante.
class BlurSettings extends StatelessWidget {
  const BlurSettings({super.key, required this.controller});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;

    return SettingsSection(
      title: 'Desfoque dos componentes',
      description:
          'Aplica um desfoque de fundo (blur) às barras e painéis flutuantes '
          'para suavizar o conteúdo do PDF atrás deles.',
      children: [
        SwitchListTile(
          key: const ValueKey('blur-use-global'),
          title: const Text('Usar desfoque global'),
          subtitle: const Text(
            'Aplica o mesmo valor a todos os componentes. '
            'Desative para ajustar cada um separadamente.',
          ),
          value: settings.blurUseGlobal,
          onChanged: (value) {
            unawaited(controller.setBlurUseGlobal(value));
          },
        ),
        const Divider(height: 1),
        if (settings.blurUseGlobal)
          _BlurSlider(
            key: const ValueKey('blur-global'),
            label: 'Todos os componentes',
            value: settings.globalBlur,
            onChanged: (value) {
              unawaited(controller.setGlobalBlur(value));
            },
          )
        else
          for (final component in TransparentComponent.values) ...[
            if (component != TransparentComponent.values.first)
              const Divider(height: 1),
            _BlurSlider(
              key: ValueKey('blur-${component.name}'),
              label: component.label,
              value: settings.localBlur(component),
              onChanged: (value) {
                unawaited(controller.setComponentBlur(component, value));
              },
            ),
          ],
      ],
    );
  }
}

/// Slider de desfoque (0 a 32 px, passo de 1 px) com o valor em destaque.
class _BlurSlider extends StatelessWidget {
  const _BlurSlider({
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
    final pixels = '${value.round()} px';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: theme.textTheme.titleSmall)),
              Text(pixels, style: theme.textTheme.labelLarge),
            ],
          ),
          Slider(
            value: value.clamp(AppSettings.minBlur, AppSettings.maxBlur),
            min: AppSettings.minBlur,
            max: AppSettings.maxBlur,
            divisions:
                ((AppSettings.maxBlur - AppSettings.minBlur) /
                        AppSettings.blurStep)
                    .round(),
            label: pixels,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
