import 'package:material_ui/material_ui.dart';

import '../../settings_section.dart';

class ViewerEntrySettings extends StatelessWidget {
  const ViewerEntrySettings({super.key, required this.onOpenViewerSettings});

  final VoidCallback onOpenViewerSettings;

  @override
  Widget build(BuildContext context) {
    return SettingsSection(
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
            'Ferramenta inicial, painel de anotações, menu de '
            'contexto, cor do marca-texto e personalização '
            'avançada.',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: onOpenViewerSettings,
        ),
      ],
    );
  }
}
