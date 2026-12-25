import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/viewer/domain/pdf_engine.dart';
import '../../features/viewer/domain/pdf_navigation_target.dart';
import '../../features/viewer/presentation/widgets/annotations_overlay.dart';
import 'mobile_panel_sheet.dart';

/// Camada de anotações específica para celular.
///
/// Ocupa a parte inferior do leitor como uma folha, com puxador visual em vez
/// de empurrar o PDF para o lado como o painel lateral do desktop. Tocar fora
/// da folha fecha o painel.
class MobileAnnotationsOverlay extends StatelessWidget {
  const MobileAnnotationsOverlay({
    super.key,
    required this.engine,
    required this.isOpen,
    required this.panelBuilder,
    required this.documentPath,
    required this.onNavigate,
    required this.onClose,
    this.heightFactor = 0.55,
  });

  final PdfEngine engine;
  final ValueListenable<bool> isOpen;
  final AnnotationsPanelBuilder? panelBuilder;
  final String? Function() documentPath;
  final PdfNavigationCallback onNavigate;
  final VoidCallback onClose;
  final double heightFactor;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: isOpen,
      builder: (context, _) {
        final builder = panelBuilder;
        if (!isOpen.value || builder == null) {
          return const Positioned.fill(child: SizedBox.shrink());
        }

        return Positioned.fill(
          child: MobilePanelSheet(
            barrierKey: const ValueKey('mobile-annotations-barrier'),
            sheetKey: const ValueKey('mobile-annotations-sheet'),
            heightFactor: heightFactor,
            onClose: onClose,
            child: ListenableBuilder(
              listenable: engine,
              builder: (context, _) {
                return builder(context, documentPath(), onNavigate);
              },
            ),
          ),
        );
      },
    );
  }
}
