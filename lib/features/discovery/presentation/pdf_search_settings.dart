import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/platform/app_platform.dart';
import '../../../core/widgets/floating_message.dart';
import '../../settings/domain/settings_controller.dart';
import '../data/pdf_access.dart';
import '../domain/pdf_search_coordinator.dart';

/// Disponibiliza o [PdfSearchCoordinator] para a Home e as configurações.
class PdfSearchScope extends InheritedWidget {
  const PdfSearchScope({
    super.key,
    required this.coordinator,
    required super.child,
  });

  final PdfSearchCoordinator coordinator;

  static PdfSearchCoordinator? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<PdfSearchScope>()
        ?.coordinator;
  }

  @override
  bool updateShouldNotify(PdfSearchScope oldWidget) =>
      coordinator != oldWidget.coordinator;
}

/// Liga e desliga a busca automática de PDFs.
///
/// Em produção recebe o [coordinator] do app. Quando usado isoladamente em
/// uma tela de configurações, ainda permite ativar a preferência no desktop e
/// pede a permissão no Android.
class PdfSearchSettings extends StatelessWidget {
  const PdfSearchSettings({
    super.key,
    required this.controller,
    this.coordinator,
    this.access = const PdfAccess(),
  });

  final SettingsController controller;
  final PdfSearchCoordinator? coordinator;
  final PdfAccess access;

  Future<void> _onChanged(BuildContext context, bool value) async {
    final search = coordinator;
    if (!value) {
      if (search != null) {
        await search.disable();
      } else {
        await controller.setAutoPdfSearchEnabled(false);
      }
      return;
    }

    final isAndroid = search?.isAndroid ?? isMobilePlatform;
    if (isAndroid && !await _confirm(context)) return;

    bool granted;
    if (search != null) {
      granted = await search.enable();
    } else if (isAndroid) {
      try {
        granted = await access.request();
      } catch (error) {
        debugPrint('Falha ao pedir permissão de arquivos: $error');
        granted = false;
      }
      if (granted) await controller.setAutoPdfSearchEnabled(true);
    } else {
      granted = true;
      await controller.setAutoPdfSearchEnabled(true);
    }

    if (!granted && context.mounted) {
      showFloatingMessage(
        context,
        'Sem permissão. Você ainda pode usar "Abrir PDF".',
      );
    }
  }

  Future<bool> _confirm(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Permitir busca de PDFs?'),
        content: const Text(
          'Para encontrar os PDFs do celular, o Detium precisa de acesso aos '
          'arquivos. O Android abrirá a tela de permissão.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Agora não'),
          ),
          FilledButton(
            key: const ValueKey('confirm-pdf-access'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Continuar'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final search = coordinator;
    final isAndroid = search?.isAndroid ?? isMobilePlatform;
    final listenable = Listenable.merge([controller, ?search]);
    return ListenableBuilder(
      listenable: listenable,
      builder: (context, _) {
        final enabled = controller.settings.autoPdfSearchEnabled;
        final permissionMissing =
            isAndroid && enabled && (search?.permissionMissing ?? false);
        final needsDirectory =
            !isAndroid &&
            enabled &&
            controller.settings.discoveryDirectories.isEmpty;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile(
              key: const ValueKey('auto-pdf-search'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Busca automática de PDFs'),
              subtitle: Text(
                isAndroid
                    ? 'Pesquisa o armazenamento do celular ao abrir o app.'
                    : 'Pesquisa as pastas cadastradas ao abrir o app.',
              ),
              value: enabled,
              onChanged: controller.isLoading
                  ? null
                  : (value) => _onChanged(context, value),
            ),
            if (needsDirectory)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Cadastre uma pasta em "Diretórios de pesquisa" para a busca '
                  'automática funcionar.',
                  key: const ValueKey('auto-pdf-search-needs-directory'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            if (permissionMissing)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sem permissão para acessar os arquivos. Permita o '
                      'acesso para a busca automática voltar a funcionar.',
                      key: const ValueKey('auto-pdf-search-permission-missing'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton(
                          key: const ValueKey('restore-pdf-access-settings'),
                          onPressed: () {
                            if (search != null) {
                              unawaited(search.restoreAccess());
                            }
                          },
                          child: const Text('Permitir acesso'),
                        ),
                        TextButton(
                          key: const ValueKey('open-pdf-access-settings'),
                          onPressed: () {
                            if (search != null) {
                              unawaited(search.openSystemSettings());
                            }
                          },
                          child: const Text('Abrir configurações'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
