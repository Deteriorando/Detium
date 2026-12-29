import 'package:material_ui/material_ui.dart';

import '../domain/settings_controller.dart';
import 'viewer_settings_page.dart';
import 'widgets/app_settings_view.dart';

/// Tela de configurações gerais do Detium (tema, cor de destaque, cartões,
/// busca automática de PDFs e diretórios de pesquisa no desktop).
///
/// As opções do visualizador ficam em uma tela separada,
/// [ViewerSettingsPage], acessível pela seção **Visualizador** desta tela e
/// pelo botão de configuração dentro do leitor.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.controller, this.pickDirectory});

  final SettingsController controller;

  /// Seletor de pastas usado na configuração dos diretórios de pesquisa.
  final Future<String?> Function()? pickDirectory;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            return AppSettingsView(
              controller: controller,
              pickDirectory: pickDirectory,
              onOpenViewerSettings: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ViewerSettingsPage(controller: controller),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
