import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:detium/core/storage/atomic_file.dart';

void main() {
  test('grava o conteúdo e não deixa arquivo temporário', () async {
    final dir = await Directory.systemTemp.createTemp('detium_atomic_file_');
    addTearDown(() => dir.delete(recursive: true));

    final file = File('${dir.path}/sub/arquivo.json');
    await writeFileAtomically(file, '{"ok":true}');

    expect(await file.readAsString(), '{"ok":true}');
    expect(await File('${file.path}.tmp').exists(), isFalse);
  });

  test(
    'substitui o arquivo existente mantendo apenas o conteúdo novo',
    () async {
      final dir = await Directory.systemTemp.createTemp('detium_atomic_file_');
      addTearDown(() => dir.delete(recursive: true));

      final file = File('${dir.path}/arquivo.json');
      await file.writeAsString('antigo');

      await writeFileAtomically(file, 'novo');

      expect(await file.readAsString(), 'novo');
      expect(await File('${file.path}.tmp').exists(), isFalse);
    },
  );

  test('em caso de falha remove o temporário e preserva o destino', () async {
    final dir = await Directory.systemTemp.createTemp('detium_atomic_file_');
    addTearDown(() => dir.delete(recursive: true));

    // Destino é um diretório: o rename falha e o temporário deve ser limpo.
    final target = Directory('${dir.path}/destino.json');
    await target.create();

    await expectLater(
      writeFileAtomically(File(target.path), 'conteúdo'),
      throwsA(isA<FileSystemException>()),
    );
    expect(await File('${target.path}.tmp').exists(), isFalse);
    expect(await target.exists(), isTrue);
  });
}
