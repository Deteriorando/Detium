import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../domain/settings_controller.dart';
import '../../settings_section.dart';

class DebugMetricsSettings extends StatelessWidget {
  const DebugMetricsSettings({super.key, required this.controller});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;

    return SettingsSection(
      title: 'Métricas exibidas',
      description:
          'Escolha quais informações aparecem no painel de desempenho.',
      children: [
        SwitchListTile(
          key: const ValueKey('debug-show-fps'),
          secondary: const Icon(Icons.speed),
          title: const Text('FPS'),
          value: settings.debugShowFps,
          onChanged: (value) {
            unawaited(controller.setDebugShowFps(value));
          },
        ),
        const Divider(height: 1),
        SwitchListTile(
          key: const ValueKey('debug-show-page-load'),
          secondary: const Icon(Icons.hourglass_bottom),
          title: const Text('Carregamento de páginas'),
          subtitle: const Text('Tempo de resposta em ms.'),
          value: settings.debugShowPageLoad,
          onChanged: (value) {
            unawaited(controller.setDebugShowPageLoad(value));
          },
        ),
        const Divider(height: 1),
        SwitchListTile(
          key: const ValueKey('debug-show-memory'),
          secondary: const Icon(Icons.memory),
          title: const Text('Memória RAM'),
          value: settings.debugShowMemory,
          onChanged: (value) {
            unawaited(controller.setDebugShowMemory(value));
          },
        ),
        const Divider(height: 1),
        SwitchListTile(
          key: const ValueKey('debug-show-storage'),
          secondary: const Icon(Icons.storage),
          title: const Text('Armazenamento do livro'),
          value: settings.debugShowStorage,
          onChanged: (value) {
            unawaited(controller.setDebugShowStorage(value));
          },
        ),
      ],
    );
  }
}
