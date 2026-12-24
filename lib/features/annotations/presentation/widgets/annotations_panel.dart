import 'package:material_ui/material_ui.dart';

import '../../domain/annotation.dart';
import '../../domain/annotations_controller.dart';
import '../../../viewer/presentation/widgets/overlay_blur.dart';
import 'annotations_list.dart';
import 'clear_annotations_button.dart';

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
                      ClearAnnotationsButton(
                        controller: controller,
                        documentPath: documentPath,
                        onRemove: onRemove,
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: AnnotationsList(
                    controller: controller,
                    documentPath: documentPath,
                    onOpenAnnotation: onOpenAnnotation,
                    onRemove: onRemove,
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
