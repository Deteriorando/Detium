import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/platform/app_capabilities.dart';
import '../../../../core/platform/app_platform.dart';
import '../../../../core/widgets/floating_message.dart';
import '../../../discovery/domain/pdf_discovery.dart';
import '../../../discovery/domain/pdf_discovery_controller.dart';
import '../../../discovery/domain/pdf_search_coordinator.dart';
import '../../../discovery/presentation/pdf_search_settings.dart';
import '../../../settings/domain/settings_controller.dart';
import 'card_rail.dart';
import 'discovered_pdf_card.dart';
import 'home_section.dart';

/// Seção de descoberta de PDFs com busca manual e automática.
class HomeDiscoverySection extends StatelessWidget {
  const HomeDiscoverySection({
    super.key,
    required this.discovery,
    required this.settings,
    required this.pdfSearch,
    required this.cornerRadius,
    required this.onOpenPdf,
    required this.onAddToLibrary,
    required this.onOpenSettings,
  });

  final PdfDiscoveryController? discovery;
  final SettingsController? settings;
  final PdfSearchCoordinator? pdfSearch;
  final double cornerRadius;
  final void Function(DiscoveredPdf pdf) onOpenPdf;
  final Future<void> Function(DiscoveredPdf pdf) onAddToLibrary;
  final VoidCallback? onOpenSettings;

  void _startSearch(BuildContext context) {
    final search = PdfSearchScope.maybeOf(context);
    final controller = discovery;
    final settingsController = settings;
    final isAndroid = search?.isAndroid ?? isMobilePlatform;
    if (isAndroid) {
      if (search != null) {
        unawaited(search.search());
        return;
      }
      if (controller == null) return;
      if (settingsController?.settings.autoPdfSearchEnabled != true) {
        showFloatingMessage(
          context,
          'Ative a busca automática de PDFs em Configurações.',
        );
        return;
      }
      unawaited(controller.search(PdfSearchCoordinator.androidDirectories));
      return;
    }
    if (controller == null || settingsController == null) return;
    final directories = settingsController.settings.discoveryDirectories;
    if (directories.isEmpty) {
      showFloatingMessage(
        context,
        'Cadastre um diretório para pesquisar PDFs.',
      );
      return;
    }
    unawaited(controller.search(directories));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final discovery = this.discovery;
    final settings = this.settings;
    final pdfSearch = this.pdfSearch;
    final isAndroid = pdfSearch?.isAndroid ?? isMobilePlatform;
    final available = discovery != null && (isAndroid || supportsPdfDiscovery);
    if (!available) {
      return HomeSection(
        title: 'PDFs encontrados',
        child: HomeSectionInset(
          child: HomeEmptySection(
            icon: Icons.folder_off_outlined,
            title: 'Descoberta automática indisponível.',
            description: isMobilePlatform
                ? 'No celular, importe PDFs manualmente pelo botão '
                      '"Abrir PDF".'
                : 'A descoberta de PDFs está disponível no Android, no Linux '
                      'e no Windows.',
          ),
        ),
      );
    }

    final autoEnabled = isAndroid
        ? (pdfSearch?.enabled ??
              settings?.settings.autoPdfSearchEnabled ??
              false)
        : true;
    if (isAndroid && !autoEnabled) {
      return HomeSection(
        title: 'PDFs encontrados',
        child: HomeSectionInset(
          child: HomeEmptySection(
            icon: Icons.search_off,
            title: 'Busca automática desativada.',
            description:
                'Ative em Configurações para encontrar os PDFs do celular.',
            action: onOpenSettings == null
                ? null
                : OutlinedButton.icon(
                    key: const ValueKey('open-discovery-settings'),
                    onPressed: onOpenSettings,
                    icon: const Icon(Icons.settings_outlined),
                    label: const Text('Abrir configurações'),
                  ),
          ),
        ),
      );
    }

    final directories = isAndroid
        ? PdfSearchCoordinator.androidDirectories
        : settings?.settings.discoveryDirectories ?? const [];
    final desktopAutoWithoutDirectories =
        !isAndroid &&
        settings?.settings.autoPdfSearchEnabled == true &&
        directories.isEmpty;
    return HomeSection(
      title: 'PDFs encontrados',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HomeSectionInset(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      key: const ValueKey('start-discovery-search'),
                      onPressed: directories.isEmpty || discovery.isRunning
                          ? null
                          : () => _startSearch(context),
                      icon: const Icon(Icons.search),
                      label: const Text('Pesquisar PDFs'),
                    ),
                    if (discovery.isRunning)
                      OutlinedButton.icon(
                        key: const ValueKey('cancel-discovery-search'),
                        onPressed: discovery.cancel,
                        icon: const Icon(Icons.stop_circle_outlined),
                        label: const Text('Cancelar pesquisa'),
                      ),
                  ],
                ),
                if (desktopAutoWithoutDirectories) ...[
                  const SizedBox(height: 10),
                  const HomeStatusNotice(
                    icon: Icons.folder_outlined,
                    text:
                        'Cadastre uma pasta em Configurações para a busca '
                        'automática de PDFs.',
                  ),
                ],
                if (isAndroid && (pdfSearch?.permissionMissing ?? false)) ...[
                  const SizedBox(height: 10),
                  const HomeStatusNotice(
                    icon: Icons.lock_outline,
                    text:
                        'Sem permissão para acessar os arquivos. Permita o '
                        'acesso novamente para pesquisar.',
                  ),
                  Wrap(
                    spacing: 4,
                    children: [
                      TextButton(
                        key: const ValueKey('restore-pdf-access'),
                        onPressed: () => unawaited(pdfSearch!.restoreAccess()),
                        child: const Text('Permitir acesso'),
                      ),
                      TextButton(
                        key: const ValueKey('open-pdf-access-settings'),
                        onPressed: () =>
                            unawaited(pdfSearch!.openSystemSettings()),
                        child: const Text('Abrir configurações'),
                      ),
                    ],
                  ),
                ],
                if (discovery.isRunning) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(),
                  const SizedBox(height: 8),
                  Text(
                    'Pesquisa em andamento… '
                    '${discovery.results.length} PDF(s) encontrado(s).',
                    key: const ValueKey('discovery-progress'),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                if (discovery.wasCancelled) ...[
                  const SizedBox(height: 10),
                  const HomeStatusNotice(
                    icon: Icons.stop_circle_outlined,
                    text:
                        'Pesquisa cancelada. Os resultados já encontrados '
                        'foram preservados.',
                  ),
                ],
                if (discovery.limitReached) ...[
                  const SizedBox(height: 10),
                  const HomeStatusNotice(
                    icon: Icons.filter_alt_outlined,
                    text:
                        'Limite máximo de '
                        '${PdfDiscoveryRequest.maxAllowedResults} resultados '
                        'atingido. Podem existir mais arquivos.',
                  ),
                ],
                if (discovery.error != null) ...[
                  const SizedBox(height: 10),
                  HomeStatusNotice(
                    icon: Icons.error_outline,
                    text: 'Erro durante a pesquisa: ${discovery.error}',
                  ),
                ],
                // Pastas bloqueadas pelo Android não são listadas.
                if (!isAndroid && discovery.issues.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  for (final issue in discovery.issues)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: HomeStatusNotice(
                        icon: Icons.warning_amber_outlined,
                        text: issue.path.isEmpty
                            ? issue.message
                            : '${issue.path}: ${issue.message}',
                      ),
                    ),
                ],
                const SizedBox(height: 14),
              ],
            ),
          ),
          if (discovery.results.isNotEmpty)
            CardRail(
              itemCount: discovery.results.length,
              itemBuilder: (context, index) {
                final pdf = discovery.results[index];
                return DiscoveredPdfCard(
                  pdf: pdf,
                  cornerRadius: cornerRadius,
                  onOpen: () => onOpenPdf(pdf),
                  onAddToLibrary: () {
                    unawaited(onAddToLibrary(pdf));
                  },
                );
              },
            )
          else if (discovery.isRunning)
            const SizedBox.shrink()
          else if (discovery.hasSearched &&
              !discovery.wasCancelled &&
              discovery.error == null)
            HomeSectionInset(
              child: HomeEmptySection(
                icon: Icons.search_off,
                title: 'Nenhum PDF encontrado.',
                description: isAndroid
                    ? 'Use "Abrir PDF" para escolher um arquivo.'
                    : 'Tente outro diretório ou ative incluir subpastas.',
              ),
            )
          else
            HomeSectionInset(
              child: HomeEmptySection(
                icon: Icons.folder_copy_outlined,
                title: 'Nenhum PDF encontrado ainda.',
                description: isAndroid
                    ? 'Toque em "Pesquisar PDFs" para procurar no celular.'
                    : 'Configure os diretórios em Configurações e inicie uma '
                          'pesquisa para localizar PDFs sem adicioná-los '
                          'automaticamente à biblioteca.',
              ),
            ),
        ],
      ),
    );
  }
}
