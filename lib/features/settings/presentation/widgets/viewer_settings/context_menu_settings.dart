import 'dart:async';

import 'package:detium/features/settings/domain/app_settings.dart';
import 'package:detium/features/settings/domain/settings_controller.dart';
import 'package:detium/features/settings/presentation/widgets/settings_section.dart';
import 'package:material_ui/material_ui.dart';

class ContextMenuSettings extends StatelessWidget {
  final SettingsController controller;

  const new({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    final theme = Theme.of(context);

    return SettingsSection(
      title: 'Menu de contexto',
      description:
          'Escolha o que acontece com o menu da seleção quando o '
          'PDF é movido ou rolado.',
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<ViewerContextMenuPosition>(
                key: const ValueKey('viewer-context-menu-position'),
                showSelectedIcon: false,
                segments: [
                  for (final position in ViewerContextMenuPosition.values)
                    ButtonSegment(
                      value: position,
                      label: Text(
                        position.label,
                        key: ValueKey('context-menu-${position.name}'),
                      ),
                      icon: Icon(switch (position) {
                        ViewerContextMenuPosition.followsPdf =>
                          Icons.open_with_rounded,
                        ViewerContextMenuPosition.fixedOnScreen =>
                          Icons.push_pin_outlined,
                      }),
                    ),
                ],
                selected: {settings.viewerContextMenuPosition},
                onSelectionChanged: (selection) {
                  unawaited(
                    controller.setViewerContextMenuPosition(selection.first),
                  );
                },
              ),
              const SizedBox(height: 10),
              Text(
                'Segue o PDF: o menu acompanha o trecho ao rolar '
                'ou mover o documento. Fixo na tela: permanece no '
                'mesmo ponto até clicar fora.',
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
