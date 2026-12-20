import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../domain/app_settings.dart';
import '../../domain/settings_controller.dart';
import 'settings_section.dart';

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
                  title: 'Ao abrir um documento',
                  description:
                      'Escolha como o leitor deve começar em cada PDF.',
                  children: [
                    SwitchListTile(
                      key: const ValueKey('viewer-start-with-selection'),
                      title: const Text('Iniciar com seleção de texto'),
                      subtitle: const Text(
                        'Abre o documento pronto para selecionar texto em vez '
                        'de mover a página.',
                      ),
                      value: settings.viewerStartWithSelection,
                      onChanged: (value) {
                        unawaited(
                          controller.setViewerStartWithSelection(value),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      key: const ValueKey('viewer-open-annotations'),
                      title: const Text('Abrir painel de anotações'),
                      subtitle: const Text(
                        'Mostra o painel lateral assim que o PDF carregar.',
                      ),
                      value: settings.viewerOpenAnnotationsOnStart,
                      onChanged: (value) {
                        unawaited(
                          controller.setViewerOpenAnnotationsOnStart(value),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SettingsSection(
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
                            key: const ValueKey(
                              'viewer-context-menu-position',
                            ),
                            showSelectedIcon: false,
                            segments: [
                              for (final position
                                  in ViewerContextMenuPosition.values)
                                ButtonSegment(
                                  value: position,
                                  label: Text(
                                    position.label,
                                    key: ValueKey(
                                      'context-menu-${position.name}',
                                    ),
                                  ),
                                  icon: Icon(
                                    switch (position) {
                                      ViewerContextMenuPosition.followsPdf =>
                                        Icons.open_with_rounded,
                                      ViewerContextMenuPosition.fixedOnScreen =>
                                        Icons.push_pin_outlined,
                                    },
                                  ),
                                ),
                            ],
                            selected: {settings.viewerContextMenuPosition},
                            onSelectionChanged: (selection) {
                              unawaited(
                                controller.setViewerContextMenuPosition(
                                  selection.first,
                                ),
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
                ),
                const SizedBox(height: 24),
                SettingsSection(
                  title: 'Rolagem com o mouse',
                  description:
                      'A roda do mouse usa rolagem animada e suave. Ajuste '
                      'quanto a página avança a cada movimento.',
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Distância por rolagem',
                                  style: theme.textTheme.titleSmall,
                                ),
                              ),
                              Text(
                                '${(settings.viewerMouseScrollAmount * 100).round()}%',
                                key: const ValueKey(
                                  'viewer-mouse-scroll-value',
                                ),
                                style: theme.textTheme.labelLarge,
                              ),
                            ],
                          ),
                          Slider(
                            key: const ValueKey('viewer-mouse-scroll-slider'),
                            value: settings.viewerMouseScrollAmount,
                            min: AppSettings.minViewerMouseScrollAmount,
                            max: AppSettings.maxViewerMouseScrollAmount,
                            divisions: 9,
                            label:
                                '${(settings.viewerMouseScrollAmount * 100).round()}%',
                            onChanged: (value) {
                              unawaited(
                                controller.setViewerMouseScrollAmount(value),
                              );
                            },
                          ),
                          Text(
                            'Valores maiores percorrem mais conteúdo por '
                            'clique da roda; 40% é o padrão (cerca de 6× mais '
                            'rápido que o padrão do pdfrx).',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SettingsSection(
                  title: 'Marca-texto',
                  description:
                      'Cor usada nas novas marcações livres feitas no leitor.',
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final color in ViewerHighlightColor.values)
                            ChoiceChip(
                              key: ValueKey('highlight-${color.name}'),
                              avatar: CircleAvatar(
                                backgroundColor: Color(color.argb),
                              ),
                              label: Text(color.label),
                              selected: settings.viewerHighlightColor == color,
                              onSelected: (_) {
                                unawaited(
                                  controller.setViewerHighlightColor(color),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SettingsSection(
                  title: 'Personalização avançada',
                  description:
                      'Esta aba vai concentrar as opções mais pesadas do '
                      'visualizador.',
                  children: [
                    _PlannedOption(
                      icon: Icons.contrast,
                      title: 'Modo escuro verdadeiro no PDF',
                      description:
                          'Inverte as páginas claras preservando imagens e '
                          'gráficos coloridos.',
                    ),
                    const Divider(height: 1),
                    _PlannedOption(
                      icon: Icons.view_agenda_outlined,
                      title: 'Layout e navegação',
                      description:
                          'Página única, rolagem contínua e direção de '
                          'leitura.',
                    ),
                    const Divider(height: 1),
                    _PlannedOption(
                      icon: Icons.zoom_in,
                      title: 'Lupa e réguas de leitura',
                      description:
                          'Ferramentas de apoio para acompanhar o texto.',
                    ),
                    const Divider(height: 1),
                    _PlannedOption(
                      icon: Icons.keyboard_outlined,
                      title: 'Atalhos personalizados',
                      description:
                          'Defina suas próprias combinações de teclado.',
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      child: Text(
                        'Essas opções ainda não estão disponíveis.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PlannedOption extends StatelessWidget {
  const _PlannedOption({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      enabled: false,
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(description),
    );
  }
}
