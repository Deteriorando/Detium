import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../domain/settings_controller.dart';
import 'components/generalSettings/appearance_settings.dart';
import 'components/generalSettings/debug_metrics_settings.dart';
import 'components/generalSettings/debug_settings.dart';
import 'components/generalSettings/viewer_entry_settings.dart';

class AppSettingsView extends StatelessWidget {
  const AppSettingsView({
    super.key,
    required this.controller,
    this.onOpenViewerSettings,
  });

  final SettingsController controller;
  final VoidCallback? onOpenViewerSettings;

  @override
  Widget build(BuildContext context) {
    final buttonResetSettings = Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        key: const ValueKey('reset-settings'),
        onPressed: () {
          unawaited(controller.reset());
        },
        icon: const Icon(Icons.restart_alt),
        label: const Text('Restaurar padrões'),
      ),
    );

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppearanceSettings(controller: controller),

                if (onOpenViewerSettings != null) ...[
                  const SizedBox(height: 24),
                  ViewerEntrySettings(
                    onOpenViewerSettings: onOpenViewerSettings!,
                  ),
                ],

                const SizedBox(height: 24),
                DebugSettings(controller: controller),
                const SizedBox(height: 24),
                DebugMetricsSettings(controller: controller),
                const SizedBox(height: 24),
                buttonResetSettings,
              ],
            ),
          ),
        ),
      ],
    );
  }
}
