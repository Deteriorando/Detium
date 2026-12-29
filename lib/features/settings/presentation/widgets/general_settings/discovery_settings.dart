import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../domain/settings_controller.dart';
import '../settings_section.dart';

/// Configuração dos diretórios usados pela descoberta automática de PDFs.
///
/// A ordem da lista é a ordem de prioridade da busca. Cada diretório tem sua
/// própria opção de incluir subpastas.
class DiscoverySettings extends StatefulWidget {
  const DiscoverySettings({
    super.key,
    required this.controller,
    this.pickDirectory,
  });

  final SettingsController controller;

  /// Seletor de pastas opcional; quando nulo, só o cadastro manual aparece.
  final Future<String?> Function()? pickDirectory;

  @override
  State<DiscoverySettings> createState() => _DiscoverySettingsState();
}

class _DiscoverySettingsState extends State<DiscoverySettings> {
  final TextEditingController _directoryController = TextEditingController();

  @override
  void dispose() {
    _directoryController.dispose();
    super.dispose();
  }

  Future<void> _addDirectory([String? value]) async {
    final path = (value ?? _directoryController.text).trim();
    if (path.isEmpty) return;
    _directoryController.clear();
    await widget.controller.addDiscoveryDirectory(path);
  }

  Future<void> _pickDirectory() async {
    final pick = widget.pickDirectory;
    if (pick == null) return;
    final path = await pick();
    if (!mounted || path == null || path.trim().isEmpty) return;
    await _addDirectory(path);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final directories = widget.controller.settings.discoveryDirectories;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
    );

    return SettingsSection(
      title: 'Diretórios de pesquisa',
      description:
          'Pastas usadas pela descoberta de PDFs. A ordem define a prioridade '
          'da busca.',
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('discovery-directory-path'),
                      controller: _directoryController,
                      decoration: InputDecoration(
                        hintText: 'Caminho do diretório',
                        isDense: true,
                        border: border,
                      ),
                      onSubmitted: _addDirectory,
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    key: const ValueKey('add-discovery-directory'),
                    onPressed: _addDirectory,
                    icon: const Icon(Icons.add),
                    label: const Text('Adicionar'),
                  ),
                  if (widget.pickDirectory != null) ...[
                    const SizedBox(width: 4),
                    IconButton(
                      key: const ValueKey('pick-discovery-directory'),
                      tooltip: 'Escolher pasta',
                      icon: const Icon(Icons.folder_open_outlined),
                      onPressed: () {
                        unawaited(_pickDirectory());
                      },
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              if (directories.isEmpty)
                Text(
                  'Nenhum diretório cadastrado.',
                  key: const ValueKey('discovery-no-directories'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              else
                for (final directory in directories)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                directory.path,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium,
                              ),
                              Row(
                                children: [
                                  Text(
                                    'Incluir subpastas',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  Switch(
                                    key: ValueKey(
                                      'discovery-directory-recursive-${directory.path}',
                                    ),
                                    value: directory.recursive,
                                    materialTapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    onChanged: (value) {
                                      unawaited(
                                        widget.controller
                                            .setDiscoveryDirectoryRecursive(
                                              directory.path,
                                              recursive: value,
                                            ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Remover diretório',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () {
                            unawaited(
                              widget.controller.removeDiscoveryDirectory(
                                directory.path,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}
