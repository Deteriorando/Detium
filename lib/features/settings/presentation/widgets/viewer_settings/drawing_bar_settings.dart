import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../domain/app_settings.dart';
import '../../../domain/settings_controller.dart';
import '../settings_section.dart';

/// Opções mobile para posicionar a barra vertical de pintura na tela.
class DrawingBarSettings extends StatelessWidget {
  const DrawingBarSettings({super.key, required this.controller});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;

    return SettingsSection(
      title: 'Barra de pintura',
      description:
          'Escolha em qual lado da tela a barra vertical de desenho fica no '
          'celular. Por padrão, ela fica no lado esquerdo.',
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: SegmentedButton<ViewerDrawingBarSide>(
            key: const ValueKey('drawing-bar-side'),
            showSelectedIcon: false,
            segments: [
              for (final side in ViewerDrawingBarSide.values)
                ButtonSegment(
                  value: side,
                  label: Text(
                    side.label,
                    key: ValueKey('drawing-bar-side-${side.name}'),
                  ),
                ),
            ],
            selected: {settings.viewerDrawingBarSide},
            onSelectionChanged: (selection) {
              unawaited(controller.setViewerDrawingBarSide(selection.first));
            },
          ),
        ),
      ],
    );
  }
}
