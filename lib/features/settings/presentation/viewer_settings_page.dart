import 'package:material_ui/material_ui.dart';

import '../domain/settings_controller.dart';
import 'widgets/viewer_settings_view.dart';

/// Tela separada de configurações do visualizador de PDF.
///
/// Pode ser aberta pelo botão de configuração na AppBar do leitor ou pela
/// seção **Visualizador** da tela geral de configurações.
class ViewerSettingsPage extends StatelessWidget {
  const ViewerSettingsPage({super.key, required this.controller});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configurações do visualizador')),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => ViewerSettingsView(controller: controller),
        ),
      ),
    );
  }
}
