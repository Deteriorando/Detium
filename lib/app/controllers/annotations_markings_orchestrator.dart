import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart' show PdfRect;

import '../../core/platform/app_platform.dart';
import '../../core/widgets/floating_message.dart';
import '../../features/annotations/domain/annotation.dart';
import '../../features/annotations/domain/annotations_controller.dart';
import '../../features/annotations/presentation/widgets/annotation_name_dialog.dart';
import '../../features/annotations/presentation/widgets/annotations_panel.dart';
import '../../features/markings/domain/marking.dart';
import '../../features/markings/domain/marking_comparison.dart';
import '../../features/markings/domain/marking_coordinator.dart';
import '../../features/markings/domain/marking_geometry.dart';
import '../../features/markings/domain/marking_overlay.dart';
import '../../features/markings/domain/markings_controller.dart';
import '../../features/markings/presentation/widgets/markings_management_panel.dart';
import '../../features/settings/domain/app_settings.dart';
import '../../features/settings/domain/settings_controller.dart';
import '../../features/viewer/domain/pdf_navigation_target.dart';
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
         keepsOwnColors: () =>
             settingsController.settings.viewerChooseColorBeforeMarking,
       );

  final AnnotationsController annotations;
  final MarkingsController markings;
  final SettingsController settingsController;
  final MarkingCoordinator markingCoordinator;

  /// Avisa o leitor para repintar quando mudam as marcações ou as cores.
  late final Listenable markingsAppearance = Listenable.merge([
    markings,
    settingsController,
  ]);

  /// Monta o painel lateral com a aparência configurada.
  Widget buildAnnotationsPanel(
    BuildContext context,
    String? documentPath,
    PdfNavigationCallback onNavigate,
  ) {
    return ListenableBuilder(
      listenable: settingsController,
      builder: (context, _) {
        final settings = settingsController.settings;
        final opacity = settings.opacityOf(
          TransparentComponent.annotationsPanel,
        );
        final blur = settings.blurOf(TransparentComponent.annotationsPanel);
        void open(Annotation annotation) {
          _navigateToAnnotation(annotation, onNavigate);
        }

        if (isMobilePlatform) {
          return MobileAnnotationsPanel(
            controller: annotations,
            documentPath: documentPath,
            onOpenAnnotation: open,
            onRemove: removeAnnotation,
            onEdit: updateAnnotation,
            opacity: opacity,
            blur: blur,
          );
        }
        return AnnotationsPanel(
          controller: annotations,
          documentPath: documentPath,
          onOpenAnnotation: open,
          onRemove: removeAnnotation,
          onEdit: updateAnnotation,
          opacity: opacity,
          blur: blur,
        );
      },
    );
  }

  /// Monta o painel de gerenciamento das marcações do documento atual.
  Widget buildMarkingsManagementPanel(
    BuildContext context,
    String? documentPath,
    PdfNavigationCallback onNavigate,
  ) {
    return ListenableBuilder(
      listenable: settingsController,
      builder: (context, _) {
        final settings = settingsController.settings;
        final opacity = settings.opacityOf(
          TransparentComponent.annotationsPanel,
        );
        final blur = settings.blurOf(TransparentComponent.annotationsPanel);
        return MarkingsManagementPanel(
          controller: markings,
          documentPath: documentPath,
          mobile: isMobilePlatform,
          opacity: opacity,
          blur: blur,
          onOpenMarking: (marking) {
            _navigateToMarking(marking, onNavigate);
          },
          sharedFreeColor: markingCoordinator.sharedFreeColor,
        );
      },
    );
  }

  /// Ponto único de navegação das marcações e anotações: foca o primeiro
  /// retângulo salvo; sem geometria, vai apenas até a página.
  void _navigateToMarking(Marking marking, PdfNavigationCallback onNavigate) {
    for (final span in marking.spans) {
      if (span.rects.isEmpty) continue;
      final rect = span.rects.first;
      onNavigate(
        span.page,
        PdfRect(rect.left, rect.top, rect.right, rect.bottom),
      );
      return;
    }
    onNavigate(marking.page);
  }

  /// Usa a marcação vinculada à anotação para chegar ao trecho; anotações
  /// antigas sem marcação vinculada caem na página salva.
  void _navigateToAnnotation(
    Annotation annotation,
    PdfNavigationCallback onNavigate,
  ) {
    for (final marking in markings.forAnnotation(annotation.id)) {
      if (marking.spans.any((span) => span.rects.isNotEmpty)) {
        _navigateToMarking(marking, onNavigate);
        return;
      }
    }
    onNavigate(annotation.page);
  }

  /// Converte as marcações do documento para o formato de pintura do leitor.
  List<MarkingOverlaySpan> buildMarkingOverlay(String documentPath) {
    return markingCoordinator.buildOverlay(documentPath);
  }

  /// Pede título, descrição e cor e salva o trecho selecionado como anotação,
  /// criando também a marcação vinculada apenas nas áreas ainda não marcadas.
  Future<void> annotateSelection(
    BuildContext context,
    String documentPath,
    String documentName,
    SelectionMarkup selection,
  ) async {
    final defaultColor = markingCoordinator.highlightColor();
    final draft = await showDialog<AnnotationDraft>(
      context: context,
      builder: (_) => AnnotationNameDialog(
        selectedText: selection.text,
        pageNumber: selection.page,
        initialColor: defaultColor,
      ),
    );
    if (draft == null || !context.mounted) return;
    final annotation = await annotations.add(
      documentPath: documentPath,
      documentName: documentName,
      name: draft.name,
      description: draft.description,
      color: draft.color,
      text: selection.text,
      page: selection.page,
    );
    // Toda anotação nasce com uma marcação vinculada, usando o mesmo trecho.
    // Ela assume o que estava marcado como livre; só as áreas que já pertencem
    // a outra anotação são ignoradas.
    final unmarked = subtractMarkedAreas(
      selection: markingCoordinator.toMarkingSpans(selection),
      existing: markings
          .forDocument(documentPath)
          .where((marking) => marking.mode == MarkingMode.annotation),
    );
    if (unmarked.isNotEmpty) {
      final linked = await markings.add(
        documentPath: documentPath,
        documentName: documentName,
        mode: MarkingMode.annotation,
        annotationId: annotation.id,
        text: selection.text,
        page: selection.page,
        color: draft.color,
        spans: unmarked,
      );
      await markings.takeOverFreeAreas(linked);
    }
    if (!context.mounted) return;
    showFloatingMessage(context, 'Anotação salva.');
  }

  /// Alterna uma marcação livre usando a cor padrão configurada.
  Future<void> freeMarking(
    BuildContext context,
    String documentPath,
    String documentName,
    SelectionMarkup selection,
  ) {
    return _toggleFreeMarking(context, documentPath, documentName, selection);
  }

  /// Alterna uma marcação convencional. A cor só é pedida por [pickColor]
  /// quando há algo novo a marcar; sem ele, usa a cor padrão.
  Future<void> conventionalMarking(
    BuildContext context,
    String documentPath,
    String documentName,
    SelectionMarkup selection, {
    Future<MarkingColor?> Function()? pickColor,
  }) {
    return _toggleFreeMarking(
      context,
      documentPath,
      documentName,
      selection,
      pickColor: pickColor,
    );
  }

  Future<void> _toggleFreeMarking(
    BuildContext context,
    String documentPath,
    String documentName,
    SelectionMarkup selection, {
    Future<MarkingColor?> Function()? pickColor,
  }) async {
    final spans = markingCoordinator.toMarkingSpans(selection);
    if (!context.mounted) return;
    if (spans.isEmpty) {
      // Sem geometria a marcação não teria onde ser pintada nem removida.
      showFloatingMessage(context, 'Não foi possível marcar este trecho.');
      return;
    }
    // Mesmo trecho de uma marcação livre: remove o destaque.
    if (await markings.removeMatchingFreeMarking(
      documentPath: documentPath,
      text: selection.text,
      spans: spans,
    )) {
      return;
    }
    if (!context.mounted) return;
    // Se a seleção mistura trecho novo com trecho já marcado, só as áreas
    // ainda não cobertas são salvas.
    final unmarked = markings.unmarkedSpans(
      documentPath: documentPath,
      spans: spans,
    );
    if (unmarked.isEmpty ||
        markings.isAlreadyMarked(
          documentPath: documentPath,
          text: selection.text,
          spans: spans,
        )) {
      // Tudo já marcado: remove as marcações livres sob a seleção. Destaques
      // de anotações só saem pelo painel de anotações.
      final touched = [
        for (final marking in markings.forDocument(documentPath))
          if (marking.mode == MarkingMode.free &&
              selectionTouchesMarking(spans, marking))
            marking,
      ];
      if (touched.isEmpty) {
        showFloatingMessage(context, 'esta parte do texto já está marcada.');
        return;
      }
      for (final marking in touched) {
        await markings.remove(marking.id);
      }
      return;
    }
    var color = markingCoordinator.highlightColor();
    if (pickColor != null) {
      final picked = await pickColor();
      if (picked == null) return;
      color = picked;
    }
    await markings.add(
      documentPath: documentPath,
      documentName: documentName,
      mode: MarkingMode.free,
      text: selection.text,
      page: selection.page,
      color: color,
      spans: unmarked,
    );
  }

  /// Atualiza título, descrição e cor da anotação.
  ///
  /// Quando a cor muda, sincroniza a marcação vinculada para o PDF refletir a
  /// nova cor.
  Future<void> updateAnnotation(
    Annotation annotation,
    AnnotationDraft draft,
  ) async {
    final updated = await annotations.update(
      annotation.id,
      name: draft.name,
      description: draft.description,
      color: draft.color,
    );
    if (updated == null || updated.color == annotation.color) return;
    await markings.updateColorForAnnotation(updated.id, updated.color);
  }

  /// Remove a anotação e todas as marcações vinculadas a ela.
  Future<void> removeAnnotation(Annotation annotation) async {
    await annotations.remove(annotation.id);
    await markings.removeByAnnotationId(annotation.id);
  }
}
