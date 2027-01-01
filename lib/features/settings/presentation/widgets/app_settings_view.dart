import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/platform/app_capabilities.dart';
import '../../../../core/platform/app_platform.dart';
import '../../../discovery/presentation/pdf_search_settings.dart';
import '../../../update/domain/update_controller.dart';
import '../../domain/settings_controller.dart';
import 'general_settings/app_information_settings.dart';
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
    final updateController = UpdateScope.maybeOf(context);
    final pdfSearch = PdfSearchScope.maybeOf(context);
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

                if (supportsPdfDiscovery || pdfSearch != null) ...[
                  const SizedBox(height: 24),
                  PdfSearchSettings(
                    controller: controller,
                    coordinator: pdfSearch,
                  ),
                ],

                if (supportsPdfDiscovery && !isMobilePlatform) ...[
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

                if (updateController != null) ...[
                  const SizedBox(height: 24),
                  _UpdateSettingsSection(controller: updateController),
                ],

                const SizedBox(height: 24),
                const AppInformationSettings(),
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

class _UpdateSettingsSection extends StatefulWidget {
  const _UpdateSettingsSection({required this.controller});

  final UpdateController controller;

  @override
  State<_UpdateSettingsSection> createState() => _UpdateSettingsSectionState();
}

class _UpdateSettingsSectionState extends State<_UpdateSettingsSection> {
  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  @override
  void didUpdateWidget(_UpdateSettingsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) _loadVersion();
  }

  void _loadVersion() {
    if (widget.controller.currentVersion == null) {
      unawaited(widget.controller.loadCurrentVersion());
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final version = controller.currentVersion;
    final checkMessage = controller.checkMessage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Atualizações', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Text(
          version == null
              ? 'Versão atual: não identificada'
              : 'Versão atual: $version',
          key: const ValueKey('current-version-label'),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            key: const ValueKey('check-for-updates'),
            onPressed: controller.isChecking
                ? null
                : () => unawaited(controller.checkForUpdates(manual: true)),
            icon: const Icon(Icons.system_update_alt),
            label: Text(
              controller.isChecking
                  ? 'Verificando atualizações…'
                  : 'Verificar atualizações',
            ),
          ),
        ),
        if (checkMessage != null) ...[
          const SizedBox(height: 8),
          Text(
            checkMessage,
            key: const ValueKey('update-check-message'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}
