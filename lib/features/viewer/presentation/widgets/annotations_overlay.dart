import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/pdf_engine.dart';

typedef AnnotationsPanelBuilder = Widget Function(
  BuildContext context,
  String? documentPath,
  ValueChanged<int> onGoToPage,
);

class AnnotationsOverlay extends StatelessWidget {
  const AnnotationsOverlay({
    super.key,
    required this.engine,
    required this.isOpen,
    required this.panelBuilder,
    required this.documentPath,
    required this.onGoToPage,
    required this.width,
  });

  final PdfEngine engine;
  final ValueListenable<bool> isOpen;
  final AnnotationsPanelBuilder? panelBuilder;
  final String? Function() documentPath;
  final ValueChanged<int> onGoToPage;
  final double width;

  @override
  Widget build(BuildContext context) {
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
              builder: (context, _) {
                return builder(context, documentPath(), onGoToPage);
              },
            ),
          );
        },
      ),
    );
  }
}
