import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../../core/platform/app_platform.dart';
import '../../../../update/domain/update_controller.dart';
import '../../../domain/app_information.dart';
import '../settings_section.dart';

/// Seção **Sobre o aplicativo** das configurações gerais.
///
/// Exibe versão instalada, criador e o texto informativo definido em
/// [AppInformation.aboutTemplate].
class AppInformationSettings extends StatefulWidget {
  const AppInformationSettings({super.key, this.loadVersion});

  /// Carrega a versão quando não existe [UpdateScope] disponível.
  ///
  /// Em produção usa [PackageInfo.fromPlatform]; testes podem injetar um
  /// carregador próprio.
  final Future<String?> Function()? loadVersion;

  @override
  State<AppInformationSettings> createState() => _AppInformationSettingsState();
}

class _AppInformationSettingsState extends State<AppInformationSettings> {
  String? _version;
  bool _fallbackRequested = false;
  bool _updateVersionRequested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final update = UpdateScope.maybeOf(context);
    if (update != null &&
        update.currentVersion == null &&
        !_updateVersionRequested) {
      _updateVersionRequested = true;
      unawaited(update.loadCurrentVersion());
    }
    if (!_fallbackRequested) {
      _fallbackRequested = true;
      unawaited(_loadFallbackVersion());
    }
  }

  Future<void> _loadFallbackVersion() async {
    try {
      final loader = widget.loadVersion ?? _packageVersion;
      final version = (await loader())?.trim();
      if (!mounted) return;
      if (version != null && version.isNotEmpty) {
        setState(() => _version = version);
      }
    } catch (_) {
      // Mantém o texto padrão quando a versão não pode ser lida.
    }
  }

  static Future<String> _packageVersion() async {
    final info = await PackageInfo.fromPlatform();
    return info.version;
  }

  @override
  Widget build(BuildContext context) {
    final update = UpdateScope.maybeOf(context);
    final version = (update?.currentVersion ?? _version)?.trim();
    final versionLabel = version == null || version.isEmpty
        ? AppInformation.fallbackVersion
        : version;
    final platform = isMobilePlatform ? 'Mobile' : 'Desktop';
    final theme = Theme.of(context);
    final text = AppInformation.render(
      version: versionLabel,
      platform: platform,
    );

    return SettingsSection(
      title: 'Sobre o aplicativo',
      description: 'Informações sobre o Detium.',
      children: [
        ListTile(
          key: const ValueKey('about-version'),
          leading: const Icon(Icons.info_outline),
          title: const Text('Versão'),
          subtitle: Text(
            versionLabel,
            key: const ValueKey('about-version-value'),
          ),
        ),
        const Divider(height: 1),
        ListTile(
          key: const ValueKey('about-creator'),
          leading: const Icon(Icons.person_outline),
          title: const Text('Criado por'),
          subtitle: const Text(
            AppInformation.creator,
            key: ValueKey('about-creator-value'),
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Informações', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              SelectableText(
                text,
                key: const ValueKey('about-text'),
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
