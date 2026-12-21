import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../domain/annotation.dart';
import '../../domain/annotations_controller.dart';
import '../../../viewer/presentation/widgets/overlay_blur.dart';
import 'annotation_card.dart';

/// Painel lateral direito com as anotações do documento aberto.
///
/// É renderizado como uma camada dentro do corpo do leitor (abaixo da AppBar),
/// ativado/desativado pelo botão de lápis. Cada card mostra nome, página e
/// horário estático da anotação; tocar no card devolve a anotação para o leitor
/// navegar até a página salva.
class AnnotationsPanel extends StatelessWidget {
  const AnnotationsPanel({
    super.key,
    required this.controller,
    required this.documentPath,
    required this.onOpenAnnotation,
    this.onRemove,
    this.opacity = 1.0,
    this.blur = 0.0,
  });

  final AnnotationsController controller;
  final String? documentPath;
  final ValueChanged<Annotation> onOpenAnnotation;

  /// Remove a anotação (e, no app, as marcações vinculadas). Quando nulo, o
  /// painel remove apenas a anotação pelo controller.
  final Future<void> Function(Annotation annotation)? onRemove;

  /// Opacidade do fundo do painel (0.0 a 1.0).
  final double opacity;

  /// Desfoque de fundo do painel, em pixels.
  final double blur;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      key: const ValueKey('annotations-panel'),
      color: theme.colorScheme.surface.withValues(alpha: opacity),
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.3),
      child: OverlayBlur(
        blur: blur,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
          ),
          child: SafeArea(
            top: false,
            left: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                  child: Row(
                    children: [
                      Icon(Icons.edit_note, color: theme.colorScheme.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Anotações',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListenableBuilder(
                    listenable: controller,
                    builder: (context, _) {
                      if (controller.isLoading) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final path = documentPath;
                      final items = path == null
                          ? const <Annotation>[]
                          : controller.forDocument(path);
                      if (items.isEmpty) {
                        return _EmptyAnnotations(hasDocument: path != null);
                      }
                      return ListView.separated(
                        key: const ValueKey('annotations-list'),
                        padding: const EdgeInsets.all(16),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final annotation = items[index];
                          return AnnotationCard(
                            key: ValueKey('annotation-card-${annotation.id}'),
                            annotation: annotation,
                            onTap: () => onOpenAnnotation(annotation),
                            onRemove: () {
                              final remove = onRemove;
                              if (remove == null) {
                                unawaited(controller.remove(annotation.id));
                              } else {
                                unawaited(remove(annotation));
                              }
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
    );
  }
}

class _EmptyAnnotations extends StatelessWidget {
  const _EmptyAnnotations({required this.hasDocument});

  final bool hasDocument;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.edit_note_outlined,
              size: 44,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: 10),
            Text(
              hasDocument
                  ? 'Nenhuma anotação neste documento.'
                  : 'Nenhum documento aberto.',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            Text(
              hasDocument
                  ? 'Selecione um texto no PDF e escolha "Anotar" no menu de contexto.'
                  : 'Abra um PDF para criar anotações.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
