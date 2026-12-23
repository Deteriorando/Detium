import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:detium/features/markings/data/json_markings_repository.dart';
import 'package:detium/features/markings/domain/marking.dart';

Marking _marking({String id = 'm1'}) {
  return Marking(
    id: id,
    documentPath: '/livros/a.pdf',
    documentName: 'a.pdf',
    mode: MarkingMode.annotation,
    annotationId: 'a1',
    text: 'Trecho marcado',
    page: 3,
    color: MarkingColor.green,
    spans: const [
      MarkingSpan(
        page: 3,
        rects: [MarkingRect(left: 12, top: 90, right: 48, bottom: 80)],
      ),
    ],
    createdAt: DateTime(2026, 12, 19, 14, 30),
  );
}

void main() {
  test('retorna vazio quando o arquivo ainda não existe', () async {
    final dir = await Directory.systemTemp.createTemp('detium_markings_json_');
    addTearDown(() => dir.delete(recursive: true));

    final repository = JsonMarkingsRepository(baseDirectory: dir.path);
    expect(await repository.loadAll(), isEmpty);
  });

  test('grava JSON legível em <base>/markings/markings.json', () async {
    final dir = await Directory.systemTemp.createTemp('detium_markings_json_');
    addTearDown(() => dir.delete(recursive: true));

    final repository = JsonMarkingsRepository(baseDirectory: dir.path);
    await repository.saveAll([_marking()]);

    final file = File('${dir.path}/markings/markings.json');
    expect(await file.exists(), isTrue);
    final raw = await file.readAsString();
    final decoded = jsonDecode(raw) as Map<String, dynamic>;

    expect(decoded['version'], JsonMarkingsRepository.schemaVersion);
    expect(decoded['markings'], hasLength(1));
    expect((decoded['markings'] as List).single['mode'], 'annotation');
    expect((decoded['markings'] as List).single['color'], 'green');
    expect(raw, contains('\n  '));
  });

  test('persiste entre instâncias do repositório', () async {
    final dir = await Directory.systemTemp.createTemp('detium_markings_json_');
    addTearDown(() => dir.delete(recursive: true));

    await JsonMarkingsRepository(baseDirectory: dir.path).saveAll([_marking()]);
    final loaded = await JsonMarkingsRepository(baseDirectory: dir.path)
        .loadAll();

    expect(loaded, [_marking()]);
  });

  test('ignora itens inválidos e mantém os válidos', () async {
    final dir = await Directory.systemTemp.createTemp('detium_markings_json_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/markings/markings.json');
    await file.parent.create(recursive: true);
    await file.writeAsString(
      jsonEncode({
        'version': 1,
        'markings': [
          _marking(id: 'ok').toJson(),
          {'id': 'sem-campos'},
        ],
      }),
    );

    final loaded = await JsonMarkingsRepository(baseDirectory: dir.path)
        .loadAll();

    expect(loaded, hasLength(1));
    expect(loaded.single.id, 'ok');
  });

  test(
    'loadEntries preserva registros problemáticos e chaves duplicadas',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'detium_markings_json_',
      );
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/markings/markings.json');
      await file.parent.create(recursive: true);
      await file.writeAsString(
        jsonEncode({
          'version': 1,
          'markings': [
            _marking(id: 'ok').toJson(),
            {'id': 'quebrada', 'documentPath': '/livros/a.pdf'},
            _marking(id: 'ok').toJson(),
            'registro solto',
          ],
        }),
      );

      final repository = JsonMarkingsRepository(baseDirectory: dir.path);
      final entries = await repository.loadEntries();

      expect(entries, hasLength(4));
      expect(entries.map((e) => e.key).toSet(), hasLength(4));
      expect(entries[0].marking, isNotNull);
      expect(entries[1].isProblematic, isTrue);
      expect(entries[1].documentPath, '/livros/a.pdf');
      expect(entries[2].id, 'ok');
      expect(entries[3].isProblematic, isTrue);
      expect(await repository.loadAll(), hasLength(2));
    },
  );

  test('arquivo vazio ou JSON corrompido não derruba o app', () async {
    final dir = await Directory.systemTemp.createTemp('detium_markings_json_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/markings/markings.json');
    await file.parent.create(recursive: true);

    final repository = JsonMarkingsRepository(baseDirectory: dir.path);
    await file.writeAsString('   ');
    expect(await repository.loadAll(), isEmpty);

    await file.writeAsString('{ isso não é json');
    expect(await repository.loadAll(), isEmpty);
  });
}
