import 'package:material_ui/material_ui.dart';

import 'dart:async';

import 'package:detium/core/platform/app_platform.dart';
import 'package:detium/features/settings/domain/settings_controller.dart';
import 'package:detium/features/settings/presentation/widgets/settings_section.dart';

class DocumentStartSettings extends StatelessWidget {
  final SettingsController controller;

  const new({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;

    return SettingsSection(
      title: 'Ao abrir um documento',
      description: 'Escolha como o leitor deve começar em cada PDF.',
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
            unawaited(controller.setViewerStartWithSelection(value));
          },
        ),
        const Divider(height: 1),
        SwitchListTile(
          key: const ValueKey('viewer-open-annotations'),
          title: const Text('Abrir painel de anotações'),
          subtitle: Text(
            isMobilePlatform
                ? 'Abre a folha de anotações assim que o PDF carregar.'
                : 'Mostra o painel lateral assim que o PDF carregar.',
          ),
          value: settings.viewerOpenAnnotationsOnStart,
          onChanged: (value) {
            unawaited(controller.setViewerOpenAnnotationsOnStart(value));
          },
        ),
      ],
    );
  }
}
