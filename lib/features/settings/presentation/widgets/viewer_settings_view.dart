import 'viewer_settings/advanced_selection_settings.dart';
import 'viewer_settings/blur_settings.dart';
import 'viewer_settings/context_menu_settings.dart';
import 'viewer_settings/document_start_settings.dart';
import 'viewer_settings/drawing_bar_settings.dart';
import 'viewer_settings/highlight_settings.dart';
import 'viewer_settings/mouse_scroll_settings.dart';
import 'viewer_settings/planned_options_settings.dart';
import 'viewer_settings/selection_handle_settings.dart';
import 'viewer_settings/transparency_settings.dart';

import 'package:material_ui/material_ui.dart';

import '../../../../core/platform/app_platform.dart';
import '../../domain/settings_controller.dart';

/// Conteúdo da tela separada de configurações do visualizador de PDF.
///
/// É o ponto de entrada para as customizações mais pesadas do leitor; por
/// enquanto reúne as preferências que já afetam a leitura.
class ViewerSettingsView extends StatelessWidget {
  const ViewerSettingsView({super.key, required this.controller});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DocumentStartSettings(controller: controller),
                if (!isMobilePlatform) ...[
                  const SizedBox(height: 24),
                  AdvancedSelectionSettings(controller: controller),
                  if (settings.viewerAdvancedSelection) ...[
                    const SizedBox(height: 24),
                    SelectionHandleSettings(controller: controller),
                  ] else ...[
                    const SizedBox(height: 24),
                    ContextMenuSettings(controller: controller),
                  ],
                  const SizedBox(height: 24),
                  MouseScrollSettings(controller: controller),
                ],
                const SizedBox(height: 24),
                HighlightSettings(controller: controller),
                if (isMobilePlatform) ...[
                  const SizedBox(height: 24),
                  DrawingBarSettings(controller: controller),
                  const SizedBox(height: 24),
                  SelectionHandleSettings(controller: controller),
                ],
                const SizedBox(height: 24),
                TransparencySettings(controller: controller),
                const SizedBox(height: 24),
                BlurSettings(controller: controller),
                const SizedBox(height: 24),
                PlannedOptionsSettings(),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
