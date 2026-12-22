import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/platform/app_capabilities.dart';
import '../../../core/platform/app_platform.dart';
import '../../../core/widgets/blocking_wait_overlay.dart';
import '../../../core/widgets/floating_message.dart';
import '../../../core/widgets/waiting_messages.dart';
import '../../discovery/domain/pdf_discovery.dart';
import '../../discovery/domain/pdf_discovery_controller.dart';
import '../../history/domain/reading_history.dart';
import '../../history/domain/reading_history_entry.dart';
import '../../library/domain/library_controller.dart';
import '../../library/domain/library_document.dart';
import '../../settings/domain/app_settings.dart';
import '../../settings/domain/settings_controller.dart';
import 'widgets/card_rail.dart';
import 'widgets/discovered_pdf_card.dart';
import 'widgets/library_document_card.dart';
import 'widgets/recent_book_tile.dart';

typedef OpenPdfCallback = Future<String?> Function();
typedef OpenRecentCallback = Future<String?> Function(
  ReadingHistoryEntry entry,
);
typedef OpenLibraryDocumentCallback = Future<String?> Function(
  LibraryDocument document,
);
typedef OpenDiscoveredPdfCallback = Future<String?> Function(DiscoveredPdf pdf);
typedef PickDirectoryCallback = Future<String?> Function();

/// Tela inicial do Detium: biblioteca, PDFs encontrados, favoritos e recentes.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.history,
    required this.onOpenPdf,
    required this.onOpenRecent,
    this.library,
    this.settingsController,
    this.discoveryController,
    this.onOpenLibraryDocument,
    this.onOpenDiscoveredPdf,
    this.pickDirectory,
    this.onOpenSettings,
  });

  final ReadingHistory history;
  final OpenPdfCallback onOpenPdf;
  final OpenRecentCallback onOpenRecent;

  /// Biblioteca persistida em SQLite; quando nula, a seção fica vazia.
  final LibraryController? library;

  /// Preferências do app (arredondamento e diretórios de pesquisa).
  final SettingsController? settingsController;

  /// Controlador da descoberta; nulo quando indisponível (mobile).
  final PdfDiscoveryController? discoveryController;

  final OpenLibraryDocumentCallback? onOpenLibraryDocument;
  final OpenDiscoveredPdfCallback? onOpenDiscoveredPdf;
  final PickDirectoryCallback? pickDirectory;

  /// Abre a tela de configurações; quando nulo, o botão não é exibido.
  final VoidCallback? onOpenSettings;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _directoryController = TextEditingController();
  bool _isWaiting = false;
  String _waitMessage = waitingPdfSelectionMessage;

  @override
  void dispose() {
    _directoryController.dispose();
    super.dispose();
  }

  Future<void> _runBlocked(
    Future<String?> Function() action, {
    required String message,
  }) async {
    if (_isWaiting) return;
    setState(() {
      _isWaiting = true;
      _waitMessage = message;
    });
    String? error;
    try {
      error = await action();
    } finally {
      if (mounted) {
        setState(() {
          _isWaiting = false;
          _waitMessage = waitingPdfSelectionMessage;
        });
      }
    }
    if (error != null && mounted) {
      showFloatingMessage(context, error);
    }
  }

  Future<void> _addDirectory([String? value]) async {
    final controller = widget.settingsController;
    if (controller == null) return;
    final path = (value ?? _directoryController.text).trim();
    if (path.isEmpty) return;
    _directoryController.clear();
    await controller.addDiscoveryDirectory(path);
  }

  Future<void> _pickDirectory() async {
    final pick = widget.pickDirectory;
    if (pick == null) return;
    final path = await pick();
    if (!mounted || path == null || path.trim().isEmpty) return;
    await _addDirectory(path);
  }

  void _startSearch() {
    final controller = widget.discoveryController;
    final settings = widget.settingsController;
    if (controller == null || settings == null) return;
    final directories = settings.settings.discoveryDirectories;
    if (directories.isEmpty) {
      showFloatingMessage(
        context,
        'Cadastre um diretório para pesquisar PDFs.',
      );
      return;
    }
    unawaited(controller.search(directories));
  }

  Future<void> _addFoundToLibrary(DiscoveredPdf pdf) async {
    final controller = widget.discoveryController;
    if (controller == null) return;
    try {
      await controller.addToLibrary(pdf);
    } catch (error) {
      if (mounted) {
        showFloatingMessage(
          context,
          'Não foi possível adicionar o PDF à biblioteca.',
        );
      }
    }
  }

  void _openLibraryDocument(LibraryDocument document) {
    final callback = widget.onOpenLibraryDocument;
    if (callback == null) return;
    unawaited(
      _runBlocked(() => callback(document), message: waitingPdfOpenMessage),
    );
  }

  void _openDiscoveredPdf(DiscoveredPdf pdf) {
    final callback = widget.onOpenDiscoveredPdf;
    if (callback == null) return;
    unawaited(_runBlocked(() => callback(pdf), message: waitingPdfOpenMessage));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final listenables = <Listenable>[
      widget.history,
      widget.library ?? const AlwaysStoppedAnimation(0),
      widget.settingsController ?? const AlwaysStoppedAnimation(0),
      widget.discoveryController ?? const AlwaysStoppedAnimation(0),
    ];
    return PopScope(
      canPop: !_isWaiting,
      child: Stack(
        children: [
          ExcludeFocus(
            excluding: _isWaiting,
            child: AbsorbPointer(
              absorbing: _isWaiting,
              child: Scaffold(
                appBar: AppBar(
                  title: const Text('Detium'),
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  actions: [
                    if (widget.onOpenSettings != null)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: IconButton(
                          key: const ValueKey('open-settings'),
                          tooltip: 'Configurações',
                          icon: const Icon(Icons.settings_outlined),
                          onPressed: widget.onOpenSettings,
                        ),
                      ),
                  ],
                ),
                body: SafeArea(
                  top: false,
                  child: ListenableBuilder(
                    listenable: Listenable.merge(listenables),
                    builder: (context, _) {
                      return SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1080),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Icon(
                                  Icons.menu_book_outlined,
                                  size: 56,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Leia melhor. Anote. Volte.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(height: 20),
                                Center(
                                  child: FilledButton.icon(
                                    onPressed: _isWaiting
                                        ? null
                                        : () {
                                            unawaited(
                                              _runBlocked(
                                                widget.onOpenPdf,
                                                message:
                                                    waitingPdfSelectionMessage,
                                              ),
                                            );
                                          },
                                    icon: const Icon(Icons.folder_open),
                                    label: const Text('Abrir PDF'),
                                  ),
                                ),
                                const SizedBox(height: 28),
                                _buildLibrarySection(theme),
                                const SizedBox(height: 28),
                                _buildDiscoverySection(theme),
                                const SizedBox(height: 28),
                                _buildFavoritesSection(theme),
                                const SizedBox(height: 28),
                                _buildRecentsSection(theme),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          if (_isWaiting)
            Positioned.fill(child: BlockingWaitOverlay(message: _waitMessage)),
        ],
      ),
    );
  }

  double get _cornerRadius =>
      widget.settingsController?.settings.pdfCardCornerRadius ??
      AppSettings.defaultPdfCardCornerRadius;

  Widget _buildLibrarySection(ThemeData theme) {
    final library = widget.library;
    final documents = library?.documents ?? const <LibraryDocument>[];
    return _HomeSection(
      title: 'Minha biblioteca',
      child: library != null && library.isLoading
          ? const _SectionLoading()
          : documents.isEmpty
          ? const _EmptySection(
              icon: Icons.library_books_outlined,
              title: 'Nenhum PDF na biblioteca ainda.',
              description:
                  'Use "Abrir PDF" ou adicione um documento encontrado para '
                  'vê-lo aqui.',
            )
          : CardRail(
              itemCount: documents.length,
              itemBuilder: (context, index) {
                final document = documents[index];
                return LibraryDocumentCard(
                  document: document,
                  cornerRadius: _cornerRadius,
                  onOpen: () => _openLibraryDocument(document),
                  onToggleFavorite: () {
                    unawaited(library!.toggleFavorite(document.id));
                  },
                );
              },
            ),
    );
  }

  Widget _buildFavoritesSection(ThemeData theme) {
    final library = widget.library;
    final favorites = library?.favorites ?? const <LibraryDocument>[];
    return _HomeSection(
      title: 'Favoritos',
      child: library != null && library.isLoading
          ? const _SectionLoading()
          : favorites.isEmpty
          ? const _EmptySection(
              icon: Icons.star_border_rounded,
              title: 'Nenhum PDF favorito ainda.',
              description:
                  'Toque na estrela de um documento da biblioteca para '
                  'favoritá-lo.',
            )
          : CardRail(
              itemCount: favorites.length,
              itemBuilder: (context, index) {
                final document = favorites[index];
                return LibraryDocumentCard(
                  document: document,
                  cornerRadius: _cornerRadius,
                  onOpen: () => _openLibraryDocument(document),
                  onToggleFavorite: () {
                    unawaited(library!.toggleFavorite(document.id));
                  },
                );
              },
            ),
    );
  }

  Widget _buildDiscoverySection(ThemeData theme) {
    final discovery = widget.discoveryController;
    final available = supportsPdfDiscovery && discovery != null;
    if (!available) {
      return _HomeSection(
        title: 'PDFs encontrados',
        child: _EmptySection(
          icon: Icons.folder_off_outlined,
          title: 'Descoberta automática indisponível.',
          description: isMobilePlatform
              ? 'No celular, importe PDFs manualmente pelo botão "Abrir PDF".'
              : 'A descoberta de PDFs está disponível no Linux e no Windows.',
        ),
      );
    }

    final settings = widget.settingsController;
    final directories =
        settings?.settings.discoveryDirectories ?? const <DiscoveryDirectory>[];
    return _HomeSection(
      title: 'PDFs encontrados',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildDirectoryManager(theme, directories),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                key: const ValueKey('start-discovery-search'),
                onPressed: directories.isEmpty || discovery.isRunning
                    ? null
                    : _startSearch,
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
            const _StatusNotice(
              icon: Icons.stop_circle_outlined,
              text:
                  'Pesquisa cancelada. Os resultados já encontrados foram '
                  'preservados.',
            ),
          ],
          if (discovery.limitReached) ...[
            const SizedBox(height: 10),
            const _StatusNotice(
              icon: Icons.filter_alt_outlined,
              text:
                  'Limite máximo de resultados atingido. Podem existir mais '
                  'arquivos.',
            ),
          ],
          if (discovery.error != null) ...[
            const SizedBox(height: 10),
            _StatusNotice(
              icon: Icons.error_outline,
              text: 'Erro durante a pesquisa: ${discovery.error}',
            ),
          ],
          if (discovery.issues.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final issue in discovery.issues)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: _StatusNotice(
                  icon: Icons.warning_amber_outlined,
                  text: issue.path.isEmpty
                      ? issue.message
                      : '${issue.path}: ${issue.message}',
                ),
              ),
          ],
          const SizedBox(height: 14),
          if (discovery.results.isNotEmpty)
            CardRail(
              itemCount: discovery.results.length,
              itemBuilder: (context, index) {
                final pdf = discovery.results[index];
                return DiscoveredPdfCard(
                  pdf: pdf,
                  cornerRadius: _cornerRadius,
                  onOpen: () => _openDiscoveredPdf(pdf),
                  onAddToLibrary: () {
                    unawaited(_addFoundToLibrary(pdf));
                  },
                );
              },
            )
          else if (discovery.isRunning)
            const SizedBox.shrink()
          else if (discovery.hasSearched &&
              !discovery.wasCancelled &&
              discovery.error == null)
            const _EmptySection(
              icon: Icons.search_off,
              title: 'Nenhum PDF encontrado.',
              description: 'Tente outro diretório ou ative incluir subpastas.',
            )
          else
            const _EmptySection(
              icon: Icons.folder_copy_outlined,
              title: 'Nenhum PDF encontrado ainda.',
              description:
                  'Cadastre diretórios acima e inicie uma pesquisa para '
                  'localizar PDFs sem adicioná-los automaticamente à '
                  'biblioteca.',
            ),
        ],
      ),
    );
  }

  Widget _buildDirectoryManager(
    ThemeData theme,
    List<DiscoveryDirectory> directories,
  ) {
    final settings = widget.settingsController;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
    );
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Diretórios de pesquisa', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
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
                  color: theme.colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.4,
                  ),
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
                                value: directory.recursive,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                onChanged: settings == null
                                    ? null
                                    : (value) {
                                        unawaited(
                                          settings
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
                      onPressed: settings == null
                          ? null
                          : () {
                              unawaited(
                                settings.removeDiscoveryDirectory(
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
    );
  }

  Widget _buildRecentsSection(ThemeData theme) {
    return _HomeSection(
      title: 'Recentes',
      child: ListenableBuilder(
        listenable: widget.history,
        builder: (context, _) {
          if (widget.history.isLoading) {
            return const _SectionLoading();
          }
          final entries = widget.history.entries;
          if (entries.isEmpty) {
            return const _EmptyHistory();
          }
          return Column(
            children: [
              for (final entry in entries)
                RecentBookTile(
                  entry: entry,
                  onOpen: () {
                    unawaited(
                      _runBlocked(
                        () => widget.onOpenRecent(entry),
                        message: waitingPdfOpenMessage,
                      ),
                    );
                  },
                  onRemove: () {
                    widget.history.remove(entry.path);
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}

class _HomeSection extends StatelessWidget {
  const _HomeSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        child,
      ],
    );
  }
}

class _SectionLoading extends StatelessWidget {
  const _SectionLoading();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: Text(
          'Carregando…',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _EmptySection extends StatelessWidget {
  const _EmptySection({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(icon, size: 36, color: theme.colorScheme.outline),
          const SizedBox(height: 6),
          Text(title, style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(
            description,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusNotice extends StatelessWidget {
  const _StatusNotice({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: theme.textTheme.bodySmall)),
      ],
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(Icons.history, size: 36, color: theme.colorScheme.outline),
          const SizedBox(height: 6),
          Text('Nenhum PDF recente ainda.', style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(
            'Os livros que você abrir aparecem aqui para continuar de onde '
            'parou.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
        ],
      ),
    );
  }
}
