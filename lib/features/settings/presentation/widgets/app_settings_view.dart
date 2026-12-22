import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/platform/app_capabilities.dart';
import '../../domain/settings_controller.dart';
import 'general_settings/appearance_settings.dart';
import 'general_settings/debug_metrics_settings.dart';
import 'general_settings/debug_settings.dart';
import 'general_settings/discovery_settings.dart';
import 'general_settings/viewer_entry_settings.dart';

class AppSettingsView extends StatelessWidget {
  const AppSettingsView({
    super.key,
    required this.controller,
    this.onOpenViewerSettings,
    this.pickDirectory,
  });

  final SettingsController controller;
  final VoidCallback? onOpenViewerSettings;

  /// Seletor de pastas usado na configuração dos diretórios de pesquisa.
  final Future<String?> Function()? pickDirectory;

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

                if (supportsPdfDiscovery) ...[
                  const SizedBox(height: 24),
                  DiscoverySettings(
                    controller: controller,
                    pickDirectory: pickDirectory,
                  ),
                ],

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
