import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/blocking_wait_overlay.dart';
import '../../../core/widgets/floating_message.dart';
import '../../../core/widgets/waiting_messages.dart';
import '../../history/domain/reading_history.dart';
import '../../history/domain/reading_history_entry.dart';
import 'widgets/recent_book_tile.dart';

typedef OpenPdfCallback = Future<String?> Function();
typedef OpenRecentCallback = Future<String?> Function(
  ReadingHistoryEntry entry,
);

/// Tela inicial do Detium: abrir um PDF ou retomar um livro recente.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.history,
    required this.onOpenPdf,
    required this.onOpenRecent,
    this.onOpenSettings,
  });

  final ReadingHistory history;
  final OpenPdfCallback onOpenPdf;
  final OpenRecentCallback onOpenRecent;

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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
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
                                            message: waitingPdfSelectionMessage,
                                          ),
                                        );
                                      },
                                icon: const Icon(Icons.folder_open),
                                label: const Text('Abrir PDF'),
                              ),
                            ),
                            const SizedBox(height: 28),
                            Text(
                              'Recentes',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            Expanded(
                              child: ListenableBuilder(
                                listenable: widget.history,
                                builder: (context, _) {
                                  if (widget.history.isLoading) {
                                    return const Center(
                                      child: CircularProgressIndicator(),
                                    );
                                  }
                                  final entries = widget.history.entries;
                                  if (entries.isEmpty) {
                                    return _EmptyHistory(theme: theme);
                                  }
                                  return ListView.builder(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    itemCount: entries.length,
                                    itemBuilder: (context, index) {
                                      final entry = entries[index];
                                      return RecentBookTile(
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
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.history, size: 40, color: theme.colorScheme.outline),
          const SizedBox(height: 8),
          Text('Nenhum PDF recente ainda.', style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(
            'Os livros que você abrir aparecem aqui para continuar de onde parou.',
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
