import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/viewer/domain/pdf_engine.dart';
import '../../features/viewer/presentation/components/annotations_overlay.dart';

/// Camada de anotações específica para celular.
///
/// Ocupa a parte inferior do leitor como uma folha, com puxador visual e botão
/// de fechar, em vez de empurrar o PDF para o lado como o painel lateral do
/// desktop.
class MobileAnnotationsOverlay extends StatelessWidget {
  const MobileAnnotationsOverlay({
    super.key,
    required this.engine,
    required this.isOpen,
    required this.panelBuilder,
    required this.documentPath,
    required this.onGoToPage,
    required this.onClose,
    this.heightFactor = 0.55,
  });

  final PdfEngine engine;
  final ValueListenable<bool> isOpen;
  final AnnotationsPanelBuilder? panelBuilder;
  final String? Function() documentPath;
  final ValueChanged<int> onGoToPage;
  final VoidCallback onClose;
  final double heightFactor;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: isOpen,
      builder: (context, _) {
        final builder = panelBuilder;
        if (!isOpen.value || builder == null) {
          return const SizedBox.shrink();
        }

        final theme = Theme.of(context);
        return Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: MediaQuery.sizeOf(context).height * heightFactor,
          child: Material(
            key: const ValueKey('mobile-annotations-sheet'),
            elevation: 16,
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            clipBehavior: Clip.antiAlias,
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  SizedBox(
                    height: 36,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.outlineVariant,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        Positioned(
                          right: 4,
                          child: IconButton(
                            key: const ValueKey('close-annotations'),
                            tooltip: 'Fechar anotações',
                            icon: const Icon(Icons.close),
                            onPressed: onClose,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListenableBuilder(
                      listenable: engine,
                      builder: (context, _) {
                        return builder(context, documentPath(), onGoToPage);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
