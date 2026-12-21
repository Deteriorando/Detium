import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../domain/settings_controller.dart';
import '../../../../domain/app_settings.dart';
import '../../settings_section.dart';

class DebugSettings extends StatelessWidget {
  const DebugSettings({super.key, required this.controller});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;

    return SettingsSection(
      title: 'Depuração',
      description:
          'O painel de desempenho só aparece no visualizador '
          'quando esta opção está ativa.',
      children: [
        SwitchListTile(
          key: const ValueKey('debug-enabled'),
          secondary: const Icon(Icons.bug_report_outlined),
          title: const Text('Modo de depuração'),
          subtitle: const Text('Exibe o painel de desempenho sobre o PDF.'),
          value: settings.debugEnabled,
          onChanged: (value) {
            unawaited(controller.setDebugEnabled(value));
          },
        ),
        const Divider(height: 1),
        ListTile(
          title: const Text('Atualizar a cada'),
          subtitle: const Text('Intervalo de atualização das métricas.'),
          trailing: DropdownButton<int>(
            key: const ValueKey('debug-refresh-interval'),
            value: settings.debugRefreshIntervalMs,
            items: [
              for (final ms in AppSettings.debugRefreshIntervalOptions)
                DropdownMenuItem(value: ms, child: Text(_formatInterval(ms))),
            ],
            onChanged: (value) {
              if (value == null) return;
              unawaited(controller.setDebugRefreshIntervalMs(value));
            },
          ),
        ),
      ],
    );
  }
}

String _formatInterval(int milliseconds) {
  if (milliseconds % 1000 == 0) {
    return '${milliseconds ~/ 1000} s';
  }

  final seconds = (milliseconds / 1000).toStringAsFixed(1).replaceAll('.', ',');

  return '$seconds s';
}
