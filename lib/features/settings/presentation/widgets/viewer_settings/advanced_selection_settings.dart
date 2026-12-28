import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../domain/settings_controller.dart';
import '../settings_section.dart';

/// Ativa no desktop o comportamento de seleção compartilhado com o mobile.
///
/// No mobile a seleção avançada é sempre obrigatória e esta seção não é
/// exibida.
class AdvancedSelectionSettings extends StatelessWidget {
  const AdvancedSelectionSettings({super.key, required this.controller});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    return SettingsSection(
      title: 'Seleção de texto',
      description:
          'Define como a seleção de texto se comporta no visualizador.',
      children: [
        SwitchListTile(
          key: const ValueKey('viewer-advanced-selection'),
          title: const Text('Seleção avançada'),
          subtitle: const Text(
            'Usa no computador o mesmo comportamento do celular: menu de '
            'contexto compacto e alças de seleção personalizáveis.',
          ),
          value: settings.viewerAdvancedSelection,
          onChanged: (value) {
            unawaited(controller.setViewerAdvancedSelection(value));
          },
        ),
      ],
    );
  }
}
