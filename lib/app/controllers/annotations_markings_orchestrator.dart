import 'package:material_ui/material_ui.dart';

import '../../core/platform/app_platform.dart';
import '../../core/widgets/floating_message.dart';
import '../../features/annotations/domain/annotation.dart';
import '../../features/annotations/domain/annotations_controller.dart';
import '../../features/annotations/presentation/widgets/annotation_name_dialog.dart';
import '../../features/annotations/presentation/widgets/annotations_panel.dart';
import '../../features/markings/domain/marking.dart';
import '../../features/markings/domain/marking_coordinator.dart';
import '../../features/markings/domain/marking_overlay.dart';
import '../../features/markings/domain/markings_controller.dart';
import '../../features/settings/domain/app_settings.dart';
import '../../features/settings/domain/settings_controller.dart';
import '../../features/viewer/domain/selection/selection_markup.dart';
import '../../mobile/annotations/mobile_annotations_panel.dart';

/// Orquestra o fluxo entre anotações, marcações e o leitor.
///
/// Concentra as regras que cruzam as duas features: toda anotação nasce com
/// uma marcação vinculada, marcações livres alternam ao clicar de novo no mesmo
/// trecho e a remoção da anotação remove as marcações vinculadas.
class AnnotationsMarkingsOrchestrator {
  AnnotationsMarkingsOrchestrator({
    required this.annotations,
    required this.markings,
    required this.settingsController,
    required MarkingColor Function() highlightColor,
  }) : markingCoordinator = MarkingCoordinator(
         controller: markings,
         highlightColor: highlightColor,
       );

  final AnnotationsController annotations;
  final MarkingsController markings;
  final SettingsController settingsController;
  final MarkingCoordinator markingCoordinator;

  /// Monta o painel lateral com a aparência configurada.
  Widget buildAnnotationsPanel(
    BuildContext context,
    String? documentPath,
    ValueChanged<int> onGoToPage,
  ) {
    return ListenableBuilder(
      listenable: settingsController,
      builder: (context, _) {
        final settings = settingsController.settings;
        final opacity = settings.opacityOf(
          TransparentComponent.annotationsPanel,
        );
        final blur = settings.blurOf(TransparentComponent.annotationsPanel);
        if (isMobilePlatform) {
          return MobileAnnotationsPanel(
            controller: annotations,
            documentPath: documentPath,
            onOpenAnnotation: (annotation) => onGoToPage(annotation.page),
            onRemove: removeAnnotation,
            opacity: opacity,
            blur: blur,
          );
        }
        return AnnotationsPanel(
          controller: annotations,
          documentPath: documentPath,
          onOpenAnnotation: (annotation) => onGoToPage(annotation.page),
          onRemove: removeAnnotation,
          opacity: opacity,
          blur: blur,
        );
      },
    );
  }

  /// Converte as marcações do documento para o formato de pintura do leitor.
  List<MarkingOverlaySpan> buildMarkingOverlay(String documentPath) {
    return markingCoordinator.buildOverlay(documentPath);
  }

  /// Pede o nome e salva o trecho selecionado como anotação, criando também a
  /// marcação vinculada apenas nas áreas ainda não marcadas.
  Future<void> annotateSelection(
    BuildContext context,
    String documentPath,
    String documentName,
    SelectionMarkup selection,
  ) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => AnnotationNameDialog(
        selectedText: selection.text,
        pageNumber: selection.page,
      ),
    );
    if (name == null || !context.mounted) return;
    final annotation = await annotations.add(
      documentPath: documentPath,
      documentName: documentName,
      name: name,
      text: selection.text,
      page: selection.page,
    );
    // Toda anotação nasce com uma marcação vinculada, usando o mesmo trecho.
    // Quadrados já marcados são ignorados: só as áreas novas são salvas; se
    // nada sobrar, a marcação existente é mantida sem duplicar.
    final spans = markingCoordinator.toMarkingSpans(selection);
    final unmarked = markings.unmarkedSpans(
      documentPath: documentPath,
      spans: spans,
    );
    if (unmarked.isNotEmpty) {
      await markings.add(
        documentPath: documentPath,
        documentName: documentName,
        mode: MarkingMode.annotation,
        annotationId: annotation.id,
        text: selection.text,
        page: selection.page,
        color: markingCoordinator.highlightColor(),
        spans: unmarked,
      );
    }
    if (!context.mounted) return;
    showFloatingMessage(context, 'Anotação salva.');
  }

  /// Salva uma marcação livre ou remove a existente ao clicar de novo no mesmo
  /// trecho. Marcações vinculadas a anotações não são removidas por aqui.
  Future<void> freeMarking(
    BuildContext context,
    String documentPath,
    String documentName,
    SelectionMarkup selection,
  ) async {
    final spans = markingCoordinator.toMarkingSpans(selection);
    if (!context.mounted) return;
    if (spans.isEmpty) {
      // Sem geometria a marcação não teria onde ser pintada nem removida.
      showFloatingMessage(context, 'Não foi possível marcar este trecho.');
      return;
    }
    // Clicar de novo no mesmo trecho de uma marcação livre remove o destaque.
    // Marcações vinculadas a anotações só saem quando a anotação é excluída
    // pelo botão do painel de anotações.
    if (await markings.removeMatchingFreeMarking(
      documentPath: documentPath,
      text: selection.text,
      spans: spans,
    )) {
      return;
    }
    if (!context.mounted) return;
    if (markings.isAlreadyMarked(
      documentPath: documentPath,
      text: selection.text,
      spans: spans,
    )) {
      showFloatingMessage(context, 'esta parte do texto já está marcada.');
      return;
    }
    // Se a seleção mistura trecho novo com trecho já marcado, salva apenas as
    // áreas ainda não cobertas; os quadrados já marcados são ignorados.
    final unmarked = markings.unmarkedSpans(
      documentPath: documentPath,
      spans: spans,
    );
    if (unmarked.isEmpty) {
      showFloatingMessage(context, 'esta parte do texto já está marcada.');
      return;
    }
    await markings.add(
      documentPath: documentPath,
      documentName: documentName,
      mode: MarkingMode.free,
      text: selection.text,
      page: selection.page,
      color: markingCoordinator.highlightColor(),
      spans: unmarked,
    );
  }

  /// Remove a anotação e todas as marcações vinculadas a ela.
  Future<void> removeAnnotation(Annotation annotation) async {
    await annotations.remove(annotation.id);
    await markings.removeByAnnotationId(annotation.id);
  }
}
