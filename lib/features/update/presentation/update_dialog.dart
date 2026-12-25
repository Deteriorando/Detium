import 'package:material_ui/material_ui.dart';

import '../domain/update_controller.dart';

/// Diálogo de aviso, progresso, confirmação e reinício da atualização.
///
/// Escuta o [UpdateController] diretamente para acompanhar a mudança de fases.
class UpdateDialog extends StatelessWidget {
  const UpdateDialog({super.key, required this.controller});

  final UpdateController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return switch (controller.phase) {
          UpdatePhase.downloading => _buildDownloading(context),
          UpdatePhase.awaitingConfirmation => _buildConfirmation(context),
          UpdatePhase.installing => _buildInstalling(context),
          UpdatePhase.installLaunched => _buildLaunchRequested(context),
          UpdatePhase.restartRequired => _buildRestartRequired(context),
          UpdatePhase.failed => _buildFailed(context),
          _ => _buildAvailable(context),
        };
      },
    );
  }

  Widget _buildAvailable(BuildContext context) {
    final release = controller.latestRelease;
    final current = controller.currentVersion;
    final message = controller.message;
    return AlertDialog(
      key: const ValueKey('update-dialog'),
      title: const Text('Atualização disponível'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                release == null
                    ? 'Nova versão disponível.'
                    : 'Versão ${release.version} disponível'
                          '${current == null ? '' : ' (instalada: $current)'}.',
                key: const ValueKey('update-version-label'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 12),
              Text(
                'Notas da versão',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 6),
              Container(
                constraints: const BoxConstraints(maxHeight: 180),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  (release?.notes.trim().isEmpty ?? true)
                      ? 'Sem notas de versão.'
                      : release!.notes,
                  key: const ValueKey('update-notes'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              if (message != null) ...[
                const SizedBox(height: 12),
                Text(
                  message,
                  key: const ValueKey('update-message'),
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          key: const ValueKey('update-later'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Depois'),
        ),
        FilledButton(
          key: const ValueKey('update-now'),
          onPressed: () => controller.startUpdate(),
          child: const Text('Atualizar'),
        ),
      ],
    );
  }

  Widget _buildDownloading(BuildContext context) {
    final progress = controller.progress;
    final percent = progress == null ? null : (progress * 100).round();
    return PopScope(
      canPop: false,
      child: AlertDialog(
        key: const ValueKey('update-dialog'),
        title: const Text('Baixando atualização'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                controller.latestRelease == null
                    ? 'Baixando…'
                    : 'Baixando o Detium ${controller.latestRelease!.version}…',
              ),
              const SizedBox(height: 16),
              LinearProgressIndicator(
                key: const ValueKey('update-progress'),
                value: progress,
              ),
              if (percent != null) ...[
                const SizedBox(height: 8),
                Text(
                  '$percent%',
                  key: const ValueKey('update-progress-label'),
                  textAlign: TextAlign.end,
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            key: const ValueKey('update-cancel-download'),
            onPressed: controller.cancelDownload,
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmation(BuildContext context) {
    final version = controller.latestRelease?.version;
    return AlertDialog(
      key: const ValueKey('update-dialog'),
      title: const Text('Instalar atualização?'),
      content: SizedBox(
        width: 420,
        child: Text(
          'O Detium será fechado para instalar a versão $version. '
          'Os dados pendentes serão salvos antes de continuar.',
        ),
      ),
      actions: [
        TextButton(
          key: const ValueKey('update-later'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Depois'),
        ),
        FilledButton(
          key: const ValueKey('update-confirm-install'),
          onPressed: () => controller.confirmInstall(),
          child: const Text('Instalar agora'),
        ),
      ],
    );
  }

  Widget _buildInstalling(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AlertDialog(
        key: const ValueKey('update-dialog'),
        title: const Text('Preparando atualização'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const LinearProgressIndicator(),
              if (controller.message != null) ...[
                const SizedBox(height: 12),
                Text(
                  controller.message!,
                  key: const ValueKey('update-message'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLaunchRequested(BuildContext context) {
    return AlertDialog(
      key: const ValueKey('update-dialog'),
      title: const Text('Instalador iniciado'),
      content: SizedBox(
        width: 420,
        child: Text(
          controller.message ??
              'Siga as instruções do instalador do sistema para concluir.',
        ),
      ),
      actions: [
        FilledButton(
          key: const ValueKey('update-close'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Fechar'),
        ),
      ],
    );
  }

  Widget _buildRestartRequired(BuildContext context) {
    final version = controller.latestRelease?.version;
    return AlertDialog(
      key: const ValueKey('update-dialog'),
      title: const Text('Atualização pronta'),
      content: SizedBox(
        width: 420,
        child: Text(
          controller.message ??
              'A versão $version foi baixada. Reinicie o Detium para usá-la.',
        ),
      ),
      actions: [
        TextButton(
          key: const ValueKey('update-later'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Depois'),
        ),
        FilledButton(
          key: const ValueKey('update-restart'),
          onPressed: () => controller.restartNow(),
          child: const Text('Reiniciar agora'),
        ),
      ],
    );
  }

  Widget _buildFailed(BuildContext context) {
    final hasReleasePage =
        controller.latestRelease?.pageUrl.trim().isNotEmpty ?? false;
    return AlertDialog(
      key: const ValueKey('update-dialog'),
      title: const Text('Não foi possível atualizar'),
      content: SizedBox(
        width: 420,
        child: Text(
          controller.message ?? 'A atualização não pôde ser concluída.',
          key: const ValueKey('update-message'),
        ),
      ),
      actions: [
        if (hasReleasePage)
          TextButton(
            key: const ValueKey('update-open-release'),
            onPressed: () => controller.openReleasePage(),
            child: const Text('Abrir página da release'),
          ),
        FilledButton(
          key: const ValueKey('update-close'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Fechar'),
        ),
      ],
    );
  }
}
