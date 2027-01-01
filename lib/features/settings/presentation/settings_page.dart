import 'package:material_ui/material_ui.dart';

import '../domain/settings_controller.dart';
import 'viewer_settings_page.dart';
import 'widgets/app_settings_view.dart';
import 'widgets/general_settings/app_information_settings.dart';

/// Tela de configurações gerais do Detium, dividida em duas abas:
/// **Geral** (tema, cor de destaque, cartões, busca automática de PDFs e
/// diretórios de pesquisa no desktop) e **Sobre** (versão, criador e texto
/// informativo do app).
///
/// As opções do visualizador ficam em uma tela separada,
/// [ViewerSettingsPage], acessível pela seção **Visualizador** da aba Geral e
/// pelo botão de configuração dentro do leitor.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.controller, this.pickDirectory});

  final SettingsController controller;

  /// Seletor de pastas usado na configuração dos diretórios de pesquisa.
  final Future<String?> Function()? pickDirectory;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Configurações'),
          bottom: const TabBar(
            tabs: [
              Tab(key: ValueKey('settings-tab-general'), text: 'Geral'),
              Tab(key: ValueKey('settings-tab-about'), text: 'Sobre'),
            ],
          ),
        ),
        body: SafeArea(
          top: false,
          child: TabBarView(
            children: [
              ListenableBuilder(
                listenable: controller,
                builder: (context, _) {
                  return AppSettingsView(
                    controller: controller,
                    pickDirectory: pickDirectory,
                    onOpenViewerSettings: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              ViewerSettingsPage(controller: controller),
                        ),
                      );
                    },
                  );
                },
              ),
              const _AppAboutTab(),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppAboutTab extends StatelessWidget {
  const _AppAboutTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: const AppInformationSettings(),
          ),
        ),
      ],
    );
  }
}
