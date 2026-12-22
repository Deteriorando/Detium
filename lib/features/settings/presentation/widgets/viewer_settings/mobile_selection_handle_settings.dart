import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../../core/platform/app_platform.dart';
import '../../../domain/app_settings.dart';
import '../../../domain/settings_controller.dart';
import '../settings_section.dart';

/// Opções mobile para as alças/indicadores de seleção de texto.
class MobileSelectionHandleSettings extends StatelessWidget {
  const MobileSelectionHandleSettings({super.key, required this.controller});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    final theme = Theme.of(context);
    return SettingsSection(
      title: 'Alças de seleção de texto',
      description:
          'Personaliza os indicadores usados para ajustar a seleção no '
          'celular.',
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<MobileSelectionHandleShape>(
                key: const ValueKey('mobile-selection-handle-shape'),
                showSelectedIcon: false,
                segments: [
                  for (final shape in MobileSelectionHandleShape.values)
                    ButtonSegment(
                      value: shape,
                      label: Text(
                        shape.label,
                        key: ValueKey('selection-handle-${shape.name}'),
                      ),
                    ),
                ],
                selected: {settings.mobileSelectionHandleShape},
                onSelectionChanged: (selection) {
                  unawaited(
                    controller.setMobileSelectionHandleShape(selection.first),
                  );
                },
              ),
              const SizedBox(height: 8),
              Text(
                isMobilePlatform
                    ? 'O formato circular é o padrão.'
                    : 'Esta opção aparece apenas nas versões mobile.',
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
