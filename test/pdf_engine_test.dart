import 'package:flutter_test/flutter_test.dart';

import 'package:detium/features/viewer/domain/pdf_engine.dart';
import 'package:detium/features/viewer/domain/pdf_tool.dart';

void main() {
  late PdfEngine engine;

  setUp(() => engine = PdfEngine());
  tearDown(() => engine.dispose());

  test('estado inicial sem documento', () {
    expect(engine.hasDocument, isFalse);
    expect(engine.tool, PdfTool.pan);
    expect(engine.isSelection, isFalse);
    expect(engine.pageLabel, '– / –');
    expect(engine.zoomLabel, '100%');
    expect(engine.canGoPreviousPage, isFalse);
    expect(engine.canGoNextPage, isFalse);
    expect(engine.canZoomIn, isFalse);
    expect(engine.canZoomOut, isFalse);
  });

  test('troca de ferramenta', () {
    engine.setTool(PdfTool.selection);
    expect(engine.tool, PdfTool.selection);
    expect(engine.isSelection, isTrue);

    engine.textSelection();
    expect(engine.tool, PdfTool.pan);
    expect(engine.isSelection, isFalse);
  });

  test('notifica crescimento de página e zoom com throttle', () async {
    var notifications = 0;
    engine.addListener(() => notifications++);

    engine.onDocumentLoaded(10);
    await Future<void>.delayed(Duration.zero);
    expect(notifications, 1);
    expect(engine.pageCount, 10);
    expect(engine.pageNumber, 1);
    expect(engine.pageLabel, '1 / 10');
    // Sem documento aberto (apenas estado), ações de página ficam bloqueadas.
    expect(engine.canGoPreviousPage, isFalse);
    expect(engine.canGoNextPage, isFalse);

    engine.onPageChanged(3);
    await Future<void>.delayed(Duration.zero);
    expect(notifications, 2);
    expect(engine.pageLabel, '3 / 10');

    // Vários eventos de zoom em rajada viram uma única notificação.
    engine.onZoomLevelChanged(1.25);
    engine.onZoomLevelChanged(1.5);
    engine.onZoomLevelChanged(1.75);
    expect(engine.zoomLevel, 1.75);
    expect(notifications, 2);

    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(notifications, 3);
    expect(engine.zoomLabel, '175%');
  });

  test('zoom exibido é relativo ao enquadramento inicial', () async {
    // O renderizador informa a escala absoluta; 100% é o enquadramento da
    // página no viewport.
    engine.onDocumentLoaded(5);
    await Future<void>.delayed(Duration.zero);
    expect(engine.zoomLabel, '100%');

    engine.onZoomLevelChanged(1.0 * 1.5);
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(engine.zoomLabel, '150%');

    // Leituras inválidas do renderizador são ignoradas.
    engine.onZoomLevelChanged(double.nan);
    engine.onZoomLevelChanged(0);
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(engine.zoomLabel, '150%');

    engine.clear();
    expect(engine.zoomLabel, '100%');
  });

  test('recarregar o mesmo documento não zera página/zoom', () async {
    engine.onDocumentLoaded(10);
    await Future<void>.delayed(Duration.zero);
    engine.onPageChanged(4);
    engine.onZoomLevelChanged(1.5);
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(engine.pageLabel, '4 / 10');
    expect(engine.zoomLabel, '150%');

    // O viewer pode chamar onViewerReady de novo (relayout) sem trocar de doc.
    engine.onDocumentLoaded(10);
    await Future<void>.delayed(Duration.zero);
    expect(engine.pageLabel, '4 / 10');
    expect(engine.zoomLabel, '150%');
  });

  test('clear incrementa a revisão do documento', () {
    final before = engine.documentRevision;
    engine.clear();
    expect(engine.documentRevision, before + 1);
    expect(engine.hasDocument, isFalse);
    expect(engine.archiveName, isNull);
  });

  test('métodos de zoom e página são seguros sem documento', () {
    expect(() => engine.zoomIn(), returnsNormally);
    expect(() => engine.zoomOut(), returnsNormally);
    expect(() => engine.resetZoom(), returnsNormally);
    expect(() => engine.previousPage(), returnsNormally);
    expect(() => engine.nextPage(), returnsNormally);
    expect(engine.zoomLabel, '100%');
  });
}
