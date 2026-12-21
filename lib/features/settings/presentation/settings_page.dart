import 'package:material_ui/material_ui.dart';

import '../domain/settings_controller.dart';
import 'viewer_settings_page.dart';
import 'widgets/app_settings_view.dart';

/// Tela de configurações gerais do Detium (tema e cor de destaque).
///
/// As opções do visualizador ficam em uma tela separada,
/// [ViewerSettingsPage], acessível pela seção **Visualizador** desta tela e
/// pelo botão de configuração dentro do leitor.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.controller});

  final SettingsController controller;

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
