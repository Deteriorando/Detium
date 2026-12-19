import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:detium/features/annotations/data/json_annotations_repository.dart';
import 'package:detium/features/annotations/domain/annotation.dart';

void main() {
  late Directory tempDir;
  late JsonAnnotationsRepository repository;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('detium_annotations_test_');
    repository = JsonAnnotationsRepository(baseDirectory: tempDir.path);
  });

  tearDown(() async {
    await repository.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  File annotationsFile() =>
      File('${tempDir.path}/$annotationsFolder/$annotationsFileName');

  Annotation sample({String id = '1', String name = 'Nota'}) {
    return Annotation(
      id: id,
      documentPath: '/livros/estudo.pdf',
      documentName: 'estudo.pdf',
      name: name,
      text: 'Trecho do PDF',
      page: 7,
      createdAt: DateTime(2026, 12, 19, 14, 30),
    );
  }

  test('retorna vazio quando o arquivo ainda não existe', () async {
    expect(await repository.loadAll(), isEmpty);
  });

  test('grava JSON legível em <base>/annotations/annotations.json', () async {
    final annotation = sample();
    await repository.saveAll([annotation]);

    final file = annotationsFile();
    expect(await file.exists(), isTrue);

    final decoded = jsonDecode(await file.readAsString());
    expect(decoded, isA<Map<String, dynamic>>());
    final payload = decoded as Map<String, dynamic>;
    expect(payload['version'], JsonAnnotationsRepository.schemaVersion);
    final list = payload['annotations'] as List<dynamic>;
    expect(list, hasLength(1));
    expect((list.single as Map<String, dynamic>)['name'], 'Nota');
    expect((list.single as Map<String, dynamic>)['page'], 7);

    final loaded = await repository.loadAll();
    expect(loaded, [annotation]);
  });

  test('persiste entre instâncias do repositório', () async {
    await repository.saveAll([sample(id: 'a', name: 'A')]);

    final reopened = JsonAnnotationsRepository(baseDirectory: tempDir.path);
    addTearDown(reopened.close);
    final loaded = await reopened.loadAll();
    expect(loaded.single.name, 'A');
  });

  test('ignora itens inválidos e mantém os válidos', () async {
    final file = annotationsFile();
    await file.parent.create(recursive: true);
    await file.writeAsString(
      jsonEncode({
        'version': 1,
        'annotations': [
          {'id': 'incompleto', 'name': 'Sem campos'},
          sample(id: 'ok', name: 'Válida').toJson(),
        ],
      }),
    );

    final loaded = await repository.loadAll();
    expect(loaded, [sample(id: 'ok', name: 'Válida')]);
  });

  test('arquivo vazio ou JSON corrompido não derruba o app', () async {
    final file = annotationsFile();
    await file.parent.create(recursive: true);

    await file.writeAsString('');
    expect(await repository.loadAll(), isEmpty);

    await file.writeAsString('{ isso não é json');
    expect(await repository.loadAll(), isEmpty);
  });
}
