import 'package:material_ui/material_ui.dart';

import '../../features/annotations/domain/annotation.dart';
import '../../features/annotations/domain/annotations_controller.dart';
import '../../features/annotations/presentation/widgets/annotation_name_dialog.dart';
import '../../features/annotations/presentation/widgets/annotations_list.dart';
import '../../features/annotations/presentation/widgets/clear_annotations_button.dart';
import '../../features/viewer/presentation/widgets/overlay_blur.dart';
import '../../features/viewer/presentation/widgets/panel_category_bar.dart';
import 'mobile_panel_sheet.dart';

/// Painel de anotações específico para celular.
///
/// No desktop o painel ocupa a lateral direita; no mobile ele é apresentado
/// como uma folha inferior dentro de [MobileAnnotationsOverlay], sem borda
/// lateral e com cabeçalho mais compacto.
class MobileAnnotationsPanel extends StatelessWidget {
  const MobileAnnotationsPanel({
    super.key,
    required this.controller,
    required this.documentPath,
    required this.onOpenAnnotation,
    this.onRemove,
    this.onEdit,
    this.opacity = 1.0,
    this.blur = 0.0,
  });

  final AnnotationsController controller;
  final String? documentPath;
  final ValueChanged<Annotation> onOpenAnnotation;

  /// Remove a anotação (e, no app, as marcações vinculadas).
  final Future<void> Function(Annotation annotation)? onRemove;

  /// Salva título, descrição e cor alterados da anotação.
  final Future<void> Function(Annotation annotation, AnnotationDraft draft)?
  onEdit;

  final double opacity;
  final double blur;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categories = PanelCategoryScope.maybeOf(context);
    final clearButton = ClearAnnotationsButton(
      controller: controller,
      documentPath: documentPath,
      onRemove: onRemove,
    );

    return Material(
      key: const ValueKey('annotations-panel'),
      color: theme.colorScheme.surface.withValues(alpha: opacity),
      borderRadius: MobilePanelHandle.borderRadius,
      child: OverlayBlur(
        borderRadius: MobilePanelHandle.borderRadius,
        blur: blur,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const MobilePanelHandle(),
            if (categories != null)
              PanelCategoryBar(
                selected: PanelCategory.annotations,
                onSelect: categories.onSelect,
              )
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: Row(
                  children: [
                    Icon(Icons.edit_note, color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Anotações',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    clearButton,
                  ],
                ),
              ),
            const Divider(height: 1),
            if (categories != null)
              Align(alignment: Alignment.centerRight, child: clearButton),
            Expanded(
              child: AnnotationsList(
                controller: controller,
                documentPath: documentPath,
                onOpenAnnotation: onOpenAnnotation,
                onRemove: onRemove,
                onEdit: onEdit,
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
