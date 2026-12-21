import 'package:detium/features/settings/presentation/widgets/settings_section.dart';
import 'package:material_ui/material_ui.dart';

class PlannedOptionsSettings extends StatelessWidget {
  const PlannedOptionsSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SettingsSection(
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
          description: 'Ferramentas de apoio para acompanhar o texto.',
        ),
        const Divider(height: 1),
        _PlannedOption(
          icon: Icons.keyboard_outlined,
          title: 'Atalhos personalizados',
          description: 'Defina suas próprias combinações de teclado.',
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
