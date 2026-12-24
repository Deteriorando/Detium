import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/platform/app_platform.dart';
import '../../../../mobile/annotations/mobile_panel_sheet.dart';
import '../../../markings/domain/marking.dart';
import '../../domain/pdf_engine.dart';

typedef MarkingsManagementPanelBuilder = Widget Function(
  BuildContext context,
  String? documentPath,
  ValueChanged<Marking> onGoToMarking,
);

/// Camada do gerenciamento de marcações aberta pela AppBar do leitor.
///
/// No desktop ocupa a lateral direita; no celular aparece como folha inferior
/// com barreira de toque fora, seguindo o padrão do painel de anotações.
class MarkingsManagementOverlay extends StatelessWidget {
  const MarkingsManagementOverlay({
    super.key,
    required this.engine,
    required this.isOpen,
    required this.panelBuilder,
    required this.documentPath,
    required this.onClose,
    required this.onGoToMarking,
    required this.width,
    this.mobileHeightFactor = 0.55,
  });

  final PdfEngine engine;
  final ValueListenable<bool> isOpen;
  final MarkingsManagementPanelBuilder? panelBuilder;
  final String? Function() documentPath;
  final VoidCallback onClose;
  final ValueChanged<Marking> onGoToMarking;
  final double width;
  final double mobileHeightFactor;

  @override
  Widget build(BuildContext context) {
    if (!isMobilePlatform) {
      return Positioned(
        top: 0,
        right: 0,
        bottom: 0,
        child: ListenableBuilder(
          listenable: isOpen,
          builder: (context, _) {
            final builder = panelBuilder;
            if (!isOpen.value || builder == null) {
              return const SizedBox.shrink();
            }
            return SizedBox(
              width: width,
              child: ListenableBuilder(
                listenable: engine,
                builder: (context, _) =>
                    builder(context, documentPath(), onGoToMarking),
              ),
            );
          },
        ),
      );
    }

    return ListenableBuilder(
      listenable: isOpen,
      builder: (context, _) {
        final builder = panelBuilder;
        if (!isOpen.value || builder == null) {
          return const Positioned.fill(child: SizedBox.shrink());
        }
        return Positioned.fill(
          child: MobilePanelSheet(
            barrierKey: const ValueKey('mobile-markings-barrier'),
            sheetKey: const ValueKey('mobile-markings-sheet'),
            heightFactor: mobileHeightFactor,
            onClose: onClose,
            child: ListenableBuilder(
              listenable: engine,
              builder: (context, _) =>
                  builder(context, documentPath(), onGoToMarking),
            ),
          ),
        );
      },
    );
  }
}
