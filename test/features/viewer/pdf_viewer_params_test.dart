import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart';

import 'package:detium/features/viewer/domain/pdf_engine.dart';
import 'package:detium/features/viewer/domain/selection_behavior.dart';
import 'package:detium/features/viewer/domain/selection_handle_shape.dart';
import 'package:detium/features/viewer/presentation/input/pdf_viewer_key_handler.dart';
import 'package:detium/features/viewer/presentation/render/pdf_viewer_params.dart';
import 'package:detium/features/viewer/presentation/selection/pdf_selection_controller.dart';

void main() {
  test(
    'scroll do mouse usa física suave e respeita a quantidade escolhida',
    () {
      final engine = PdfEngine();
      addTearDown(engine.dispose);
      final selection = PdfSelectionController(
        engine: engine,
        onMessage: (_) {},
      );
      addTearDown(selection.dispose);
      final keyHandler = PdfViewerKeyHandler(
        engine: engine,
        selection: selection,
      );

      final params = buildPdfViewerParams(
        engine: engine,
        selection: selection,
        keyHandler: keyHandler,
        mouseScrollAmount: 0.5,
      );

      expect(params.scrollByMouseWheel, 0.5 * mouseScrollSpeedScale);
      expect(
        params.interactionDelegateProvider,
        const PdfViewerScrollInteractionDelegateProviderPhysics(),
      );

      final defaults = buildPdfViewerParams(
        engine: engine,
        selection: selection,
        keyHandler: keyHandler,
      );
      expect(
        defaults.scrollByMouseWheel,
        defaultMouseScrollAmount * mouseScrollSpeedScale,
      );
      expect(defaults.textSelectionParams!.buildSelectionHandle, isNull);
      expect(defaults.buildContextMenu, isNotNull);

      final styled = buildPdfViewerParams(
        engine: engine,
        selection: selection,
        keyHandler: keyHandler,
        selectionBehavior: const PdfSelectionBehavior.advanced(
          handleShape: PdfSelectionHandleShape.circular,
        ),
      );
      expect(styled.textSelectionParams!.buildSelectionHandle, isNotNull);
    },
  );
}
