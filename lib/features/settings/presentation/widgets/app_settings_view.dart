import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../domain/app_settings.dart';
import '../../domain/settings_controller.dart';
import 'settings_section.dart';

/// Conteúdo da tela de configurações gerais do Detium.
class AppSettingsView extends StatelessWidget {
  const AppSettingsView({
    super.key,
    required this.controller,
    this.onOpenViewerSettings,
  });

  final SettingsController controller;

  /// Abre a tela separada de configurações do visualizador.
  final VoidCallback? onOpenViewerSettings;

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SettingsSection(
                  title: 'Aparência',
                  description:
                      'O tema e a cor de destaque valem para todo o aplicativo.',
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Tema', style: theme.textTheme.titleSmall),
                          const SizedBox(height: 10),
                          SegmentedButton<AppThemeMode>(
                            key: const ValueKey('theme-mode-selector'),
                            showSelectedIcon: false,
                            segments: const [
                              ButtonSegment(
                                value: AppThemeMode.system,
                                label: Text('Sistema'),
                                icon: Icon(Icons.brightness_auto_outlined),
                              ),
                              ButtonSegment(
                                value: AppThemeMode.light,
                                label: Text('Claro'),
                                icon: Icon(Icons.light_mode_outlined),
                              ),
                              ButtonSegment(
                                value: AppThemeMode.dark,
                                label: Text('Escuro'),
                                icon: Icon(Icons.dark_mode_outlined),
                              ),
                            ],
                            selected: {settings.themeMode},
                            onSelectionChanged: (selection) {
                              unawaited(
                                controller.setThemeMode(selection.first),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Cor de destaque',
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final color in AppAccentColor.values)
                                ChoiceChip(
                                  key: ValueKey('accent-${color.name}'),
                                  avatar: CircleAvatar(
                                    backgroundColor: Color(color.argb),
                                  ),
                                  label: Text(color.label),
                                  selected: settings.accentColor == color,
                                  onSelected: (_) {
                                    unawaited(controller.setAccentColor(color));
                                  },
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (onOpenViewerSettings != null) ...[
                  const SizedBox(height: 24),
                  SettingsSection(
                    title: 'Visualizador',
                    description:
                        'As opções do leitor ficam em uma tela separada, '
                        'acessível também pelo botão de configuração no '
                        'próprio visualizador.',
                    children: [
                      ListTile(
                        key: const ValueKey('open-viewer-settings'),
                        leading: const Icon(Icons.tune),
                        title: const Text('Configurações do visualizador'),
                        subtitle: const Text(
                          'Ferramenta inicial, painel de anotações, cor do '
                          'marca-texto e personalização avançada.',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: onOpenViewerSettings,
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    key: const ValueKey('reset-settings'),
                    onPressed: () {
                      unawaited(controller.reset());
                    },
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('Restaurar padrões'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
