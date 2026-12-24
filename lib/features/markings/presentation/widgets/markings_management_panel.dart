import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../mobile/annotations/mobile_panel_sheet.dart';
import '../../../viewer/presentation/widgets/overlay_blur.dart';
import '../../../viewer/presentation/widgets/panel_category_bar.dart';
import '../../domain/marking.dart';
import '../../domain/marking_entry.dart';
import '../../domain/markings_controller.dart';
import 'marking_management_card.dart';
import 'markings_clear_confirmation_dialog.dart';

/// Painel de gerenciamento das marcações do documento aberto.
///
/// Lista as marcações livres e os registros antigos/problemáticos,
/// permite remover um item por vez e oferece uma ação separada para limpar
/// todas as marcações do documento atual, sempre com confirmação.
class MarkingsManagementPanel extends StatelessWidget {
  const MarkingsManagementPanel({
    super.key,
    required this.controller,
    required this.documentPath,
    this.mobile = false,
    this.opacity = 1.0,
    this.blur = 0.0,
    this.onOpenMarking,
    this.sharedFreeColor,
  });

  final MarkingsController controller;
  final String? documentPath;
  final bool mobile;
  final double opacity;
  final double blur;

  /// Chamado ao clicar no card de uma marcação válida.
  final ValueChanged<Marking>? onOpenMarking;

  /// Quando informada, é a cor exibida em todas as marcações livres.
  final MarkingColor? sharedFreeColor;

  Future<void> _confirmAndClear(
    BuildContext context,
    String path,
  ) async {
    final confirmed = await showClearMarkingsConfirmationDialog(context);
    if (!confirmed) return;
    await controller.removeForDocument(path);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categories = PanelCategoryScope.maybeOf(context);

    return Material(
      key: const ValueKey('markings-management-panel'),
      color: theme.colorScheme.surface.withValues(alpha: opacity),
      elevation: mobile ? 0 : 8,
      shadowColor: Colors.black.withValues(alpha: 0.3),
      clipBehavior: Clip.antiAlias,
      borderRadius: mobile ? MobilePanelHandle.borderRadius : null,
      child: OverlayBlur(
        borderRadius: mobile ? MobilePanelHandle.borderRadius : null,
        blur: blur,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: mobile
                ? null
                : Border(
                    left: BorderSide(color: theme.colorScheme.outlineVariant),
                  ),
          ),
          child: SafeArea(
            top: false,
            left: !mobile,
            child: ListenableBuilder(
              listenable: controller,
              builder: (context, _) {
                final path = documentPath;
                final entries = path == null
                    ? const <MarkingEntry>[]
                    // Destaques de anotações são gerenciados só pelo painel
                    // de anotações.
                    : [
                        for (final entry in controller.entriesForDocument(path))
                          if (entry.marking?.mode != MarkingMode.annotation)
                            entry,
                      ];
                final clearButton = TextButton.icon(
                  key: const ValueKey('clear-document-markings'),
                  onPressed: path == null || entries.isEmpty
                      ? null
                      : () => unawaited(_confirmAndClear(context, path)),
                  icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                  label: const Text('Limpar todas'),
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (mobile) const MobilePanelHandle(),
                    if (categories != null)
                      Padding(
                        padding: EdgeInsets.only(top: mobile ? 0 : 8),
                        child: PanelCategoryBar(
                          selected: PanelCategory.markings,
                          onSelect: categories.onSelect,
                        ),
                      )
                    else
                      Padding(
                        padding: mobile
                            ? const EdgeInsets.fromLTRB(16, 4, 16, 10)
                            : const EdgeInsets.fromLTRB(20, 14, 16, 12),
                        child: Row(
                          children: [
                            Icon(
                              Icons.highlight_alt_rounded,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Marcações',
                                style: mobile
                                    ? theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      )
                                    : theme.textTheme.titleLarge?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                              ),
                            ),
                            if (mobile) clearButton,
                          ],
                        ),
                      ),
                    const Divider(height: 1),
                    if (mobile && categories != null)
                      Align(
                        alignment: Alignment.centerRight,
                        child: clearButton,
                      ),
                    Expanded(
                      child: _buildBody(context, path, entries),
                    ),
                    if (!mobile) ...[
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: clearButton,
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    String? path,
    List<MarkingEntry> entries,
  ) {
    final theme = Theme.of(context);
    if (controller.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (entries.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            path == null
                ? 'Nenhum documento aberto.'
                : 'Nenhuma marcação neste documento.',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall,
          ),
        ),
      );
    }
    return ListView.separated(
      key: const ValueKey('markings-management-list'),
      padding: mobile
          ? const EdgeInsets.fromLTRB(12, 12, 12, 16)
          : const EdgeInsets.all(16),
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final entry = entries[index];
        final marking = entry.marking;
        final open = onOpenMarking;
        return MarkingManagementCard(
          key: ValueKey('marking-management-card-${entry.key}'),
          entry: entry,
          color: marking?.mode == MarkingMode.free ? sharedFreeColor : null,
          onTap: marking == null || open == null ? null : () => open(marking),
          onRemove: () {
            unawaited(controller.removeEntry(entry.key));
          },
        );
      },
    );
  }
}
