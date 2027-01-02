import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/blocking_wait_overlay.dart';
import '../../../core/widgets/floating_message.dart';
import '../../../core/widgets/waiting_messages.dart';
import '../../discovery/domain/pdf_discovery.dart';
import '../../discovery/domain/pdf_discovery_controller.dart';
import '../../discovery/presentation/pdf_search_settings.dart';
import '../../history/domain/reading_history.dart';
import '../../history/domain/reading_history_entry.dart';
import '../../library/domain/library_controller.dart';
import '../../library/domain/library_document.dart';
import '../../settings/domain/app_settings.dart';
import '../../settings/domain/settings_controller.dart';
import 'widgets/card_rail.dart';
import 'widgets/home_discovery_section.dart';
import 'widgets/home_library_section.dart';
import 'widgets/home_recents_section.dart';

typedef OpenPdfCallback = Future<String?> Function();
typedef OpenRecentCallback = Future<String?> Function(
  ReadingHistoryEntry entry,
);
typedef OpenLibraryDocumentCallback = Future<String?> Function(
  LibraryDocument document,
);
typedef OpenDiscoveredPdfCallback = Future<String?> Function(DiscoveredPdf pdf);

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
    this.onOpenSettings,
  });

  final ReadingHistory history;
  final OpenPdfCallback onOpenPdf;
  final OpenRecentCallback onOpenRecent;

  /// Biblioteca persistida em SQLite; quando nula, a seção fica vazia.
  final LibraryController? library;

  /// Preferências do app (arredondamento e diretórios de pesquisa).
  final SettingsController? settingsController;

  /// Controlador da descoberta; nulo quando indisponível (iOS/macOS).
  final PdfDiscoveryController? discoveryController;

  final OpenLibraryDocumentCallback? onOpenLibraryDocument;
  final OpenDiscoveredPdfCallback? onOpenDiscoveredPdf;

  /// Abre a tela de configurações; quando nulo, o botão não é exibido.
  final VoidCallback? onOpenSettings;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _isWaiting = false;
  String _waitMessage = waitingPdfSelectionMessage;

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
    final pdfSearch = PdfSearchScope.maybeOf(context);
    final listenables = <Listenable>[
      pdfSearch ?? const AlwaysStoppedAnimation(0),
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
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: 1080 + CardRail.sideGutter * 2,
                            ),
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
                                _buildLibrarySection(),
                                const SizedBox(height: 28),
                                HomeDiscoverySection(
                                  discovery: widget.discoveryController,
                                  settings: widget.settingsController,
                                  pdfSearch: pdfSearch,
                                  cornerRadius: _cornerRadius,
                                  onOpenPdf: _openDiscoveredPdf,
                                  onAddToLibrary: _addFoundToLibrary,
                                  onOpenSettings: widget.onOpenSettings,
                                ),
                                const SizedBox(height: 28),
                                _buildFavoritesSection(),
                                const SizedBox(height: 28),
                                HomeRecentsSection(
                                  history: widget.history,
                                  onOpenEntry: (entry) {
                                    unawaited(
                                      _runBlocked(
                                        () => widget.onOpenRecent(entry),
                                        message: waitingPdfOpenMessage,
                                      ),
                                    );
                                  },
                                  onRemoveEntry: widget.history.remove,
                                ),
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

  Widget _buildLibrarySection() {
    final library = widget.library;
    final documents = library?.documents ?? const <LibraryDocument>[];
    return HomeLibrarySection(
      title: 'Minha biblioteca',
      documents: documents,
      isLoading: library?.isLoading ?? false,
      cornerRadius: _cornerRadius,
      emptyIcon: Icons.library_books_outlined,
      emptyTitle: 'Nenhum PDF na biblioteca ainda.',
      emptyDescription:
          'Use "Abrir PDF" ou adicione um documento encontrado '
          'para vê-lo aqui.',
      onOpen: _openLibraryDocument,
      onToggleFavorite: (id) => library!.toggleFavorite(id),
    );
  }

  Widget _buildFavoritesSection() {
    final library = widget.library;
    final favorites = library?.favorites ?? const <LibraryDocument>[];
    return HomeLibrarySection(
      title: 'Favoritos',
      documents: favorites,
      isLoading: library?.isLoading ?? false,
      cornerRadius: _cornerRadius,
      emptyIcon: Icons.star_border_rounded,
      emptyTitle: 'Nenhum PDF favorito ainda.',
      emptyDescription:
          'Toque na estrela de um documento da biblioteca para '
          'favoritá-lo.',
      onOpen: _openLibraryDocument,
      onToggleFavorite: (id) => library!.toggleFavorite(id),
    );
  }
}
