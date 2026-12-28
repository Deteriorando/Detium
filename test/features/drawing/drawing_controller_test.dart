import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:detium/features/drawing/data/json_drawings_repository.dart';
import 'package:detium/features/drawing/domain/drawing_controller.dart';
import 'package:detium/features/drawing/domain/drawing_stroke.dart';

const _stroke = DrawingStroke(
  documentPath: '/a.pdf',
  page: 1,
  argb: 0xFF111111,
  width: 2,
  points: [DrawingPoint(0, 0), DrawingPoint(100, 0)],
);

void main() {
  late Directory directory;

  setUp(() async => directory = await Directory.systemTemp.createTemp());
  tearDown(() => directory.delete(recursive: true));

  DrawingController create() => DrawingController(
    repository: JsonDrawingsRepository(baseDirectory: directory.path),
  );

  test('salva o desenho em JSON e lê de volta', () async {
    await create().add(_stroke);

    final other = create();
    await other.load();

    final saved = other.forDocument('/a.pdf').single;
    expect(saved.width, 2);
    expect(saved.points.last.x, 100);
  });

  test('borracha apaga só o que está no círculo e desfazer devolve', () async {
    final controller = create();
    await controller.add(_stroke);

    controller.eraseAt('/a.pdf', 1, const DrawingPoint(50, 20), 5);
    expect(controller.forDocument('/a.pdf'), hasLength(1));

    // Raio 5 mais metade da espessura (1): sai o trecho de x=44 a x=56.
    controller.eraseAt('/a.pdf', 1, const DrawingPoint(50, 0), 5);
    await controller.endErase();
    final parts = controller.forDocument('/a.pdf').toList();
    expect(parts, hasLength(2));
    expect(parts.first.points.last.x, closeTo(44, 0.01));
    expect(parts.last.points.first.x, closeTo(56, 0.01));

    await controller.undo();
    expect(controller.forDocument('/a.pdf').single.points, hasLength(2));
  });

  test('recupera, apaga e limpa traços pelo caminho normalizado', () async {
    final controller = create();
    await controller.add(_stroke);
    await controller.add(
      const DrawingStroke(
        documentPath: '/pasta/../a.pdf',
        page: 1,
        argb: 0xFF111111,
        width: 2,
        points: [DrawingPoint(0, 100), DrawingPoint(100, 100)],
      ),
    );

    expect(controller.forDocument('/a.pdf'), hasLength(2));
    expect(controller.forDocument('/a.pdf').last.documentPath, '/a.pdf');

    controller.eraseAt('/./a.pdf', 1, const DrawingPoint(50, 0), 5);
    await controller.endErase();
    expect(controller.forDocument('/pasta/../a.pdf'), hasLength(3));

    await controller.clearPage('/a.pdf', 1);
    expect(controller.forDocument('/a.pdf'), isEmpty);
  });
}
