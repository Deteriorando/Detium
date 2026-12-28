import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:detium/features/discovery/data/io_pdf_discovery.dart';
import 'package:detium/features/discovery/domain/pdf_discovery.dart';

const List<int> _pdfHeader = [0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x34];

Future<void> _touch(String path, {List<int> bytes = _pdfHeader}) async {
  final file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes);
}

Future<List<PdfDiscoveryEvent>> _collect(
  PdfDiscovery discovery,
  PdfDiscoveryRequest request,
) {
  return discovery.discover(request).toList();
}

List<String> _foundPaths(List<PdfDiscoveryEvent> events) {
  return [
    for (final event in events)
      if (event is PdfFoundEvent) event.pdf.path,
  ];
}

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('detium_discovery_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('respeita recursividade por diretório e ordem de prioridade', () async {
    final first = Directory('${tempDir.path}/primeiro');
    final second = Directory('${tempDir.path}/segundo');
    await _touch('${first.path}/a.pdf');
    await _touch('${first.path}/sub/b.PDF');
    await _touch('${second.path}/c.pdf');
    await _touch('${first.path}/ignorado.txt');

    final discovery = const IoPdfDiscovery();
    final nonRecursive = await _collect(
      discovery,
      PdfDiscoveryRequest(
        directories: [
          DiscoveryDirectory(path: first.path, recursive: false),
          DiscoveryDirectory(path: second.path, recursive: false),
        ],
        cancellation: DiscoveryCancellation(),
      ),
    );
    final nonRecursivePaths = _foundPaths(nonRecursive);
    expect(nonRecursivePaths, hasLength(2));
    expect(nonRecursivePaths.first, '${first.path}/a.pdf');
    expect(nonRecursivePaths.last, '${second.path}/c.pdf');

    final recursive = await _collect(
      discovery,
      PdfDiscoveryRequest(
        directories: [
          DiscoveryDirectory(path: first.path, recursive: true),
          DiscoveryDirectory(path: second.path, recursive: true),
        ],
        cancellation: DiscoveryCancellation(),
      ),
    );
    final recursivePaths = _foundPaths(recursive);
    expect(
      recursivePaths,
      containsAll([
        '${first.path}/a.pdf',
        '${first.path}/sub/b.PDF',
        '${second.path}/c.pdf',
      ]),
    );
    // Primeiro diretório tem prioridade sobre o segundo.
    expect(
      recursivePaths.indexOf('${first.path}/sub/b.PDF'),
      lessThan(recursivePaths.indexOf('${second.path}/c.pdf')),
    );
  });

  test('deduplica diretórios sobrepostos pelo caminho normalizado', () async {
    final root = Directory('${tempDir.path}/biblioteca');
    await _touch('${root.path}/livro.pdf');

    final events = await _collect(
      const IoPdfDiscovery(),
      PdfDiscoveryRequest(
        directories: [
          DiscoveryDirectory(path: root.path, recursive: true),
          DiscoveryDirectory(
            path: '${root.path}/../biblioteca',
            recursive: false,
          ),
          DiscoveryDirectory(path: root.path, recursive: false),
        ],
        cancellation: DiscoveryCancellation(),
      ),
    );

    expect(_foundPaths(events), ['${root.path}/livro.pdf']);
  });

  test(
    'deduplica sobreposição também no estilo de caminho do Windows',
    () async {
      final root = Directory('${tempDir.path}/win');
      await _touch('${root.path}/livro.pdf');

      final events = await _collect(
        const IoPdfDiscovery(windowsPathStyle: true),
        PdfDiscoveryRequest(
          directories: [
            DiscoveryDirectory(path: root.path, recursive: true),
            DiscoveryDirectory(path: '${root.path}/../win', recursive: false),
          ],
          cancellation: DiscoveryCancellation(),
        ),
      );

      expect(_foundPaths(events), ['${root.path}/livro.pdf']);
    },
  );

  test(
    'limite encerra controladamente e sinaliza possíveis resultados',
    () async {
      final dir = Directory('${tempDir.path}/muitos');
      for (var i = 0; i < 5; i++) {
        await _touch('${dir.path}/livro_$i.pdf');
      }

      final events = await _collect(
        const IoPdfDiscovery(),
        PdfDiscoveryRequest(
          directories: [DiscoveryDirectory(path: dir.path)],
          maxResults: 2,
          cancellation: DiscoveryCancellation(),
        ),
      );

      expect(_foundPaths(events), hasLength(2));
      final completed = events.whereType<PdfDiscoveryCompletedEvent>().single;
      expect(completed.foundCount, 2);
      expect(completed.limitReached, isTrue);
      expect(completed.cancelled, isFalse);
    },
  );

  test('limita a busca a 100 PDFs mesmo com pedido maior', () async {
    final dir = Directory('${tempDir.path}/limite100');
    for (var i = 0; i < 105; i++) {
      await _touch('${dir.path}/livro_$i.pdf');
    }

    final events = await _collect(
      const IoPdfDiscovery(),
      PdfDiscoveryRequest(
        directories: [DiscoveryDirectory(path: dir.path)],
        maxResults: 500,
        cancellation: DiscoveryCancellation(),
      ),
    );

    expect(_foundPaths(events), hasLength(100));
    final completed = events.whereType<PdfDiscoveryCompletedEvent>().single;
    expect(completed.foundCount, 100);
    expect(completed.limitReached, isTrue);
    expect(completed.cancelled, isFalse);
  });

  test('cancelamento preserva resultados já encontrados', () async {
    final dir = Directory('${tempDir.path}/cancelar');
    await _touch('${dir.path}/a.pdf');
    await _touch('${dir.path}/b.pdf');

    final cancellation = DiscoveryCancellation();
    final events = <PdfDiscoveryEvent>[];
    final done = Completer<void>();

    const IoPdfDiscovery()
        .discover(
          PdfDiscoveryRequest(
            directories: [DiscoveryDirectory(path: dir.path)],
            cancellation: cancellation,
          ),
        )
        .listen((event) {
          events.add(event);
          if (event is PdfFoundEvent) cancellation.cancel();
        }, onDone: done.complete);

    await done.future;

    final found = events
        .whereType<PdfFoundEvent>()
        .map((event) => event.pdf.name)
        .toList();
    expect(found, hasLength(1));
    expect(found.single, anyOf('a.pdf', 'b.pdf'));
    final completed = events.whereType<PdfDiscoveryCompletedEvent>().single;
    expect(completed.cancelled, isTrue);
    expect(completed.limitReached, isFalse);
    expect(completed.foundCount, 1);
  });

  test(
    'diretórios inválidos/inacessíveis geram aviso sem falhar a busca',
    () async {
      final valid = Directory('${tempDir.path}/valido');
      await _touch('${valid.path}/ok.pdf');
      final notADirectory = File('${tempDir.path}/arquivo.txt');
      await notADirectory.writeAsString('não é pasta');

      final events = await _collect(
        const IoPdfDiscovery(),
        PdfDiscoveryRequest(
          directories: [
            DiscoveryDirectory(path: '${tempDir.path}/nao_existe'),
            DiscoveryDirectory(path: notADirectory.path),
            DiscoveryDirectory(path: '   '),
            DiscoveryDirectory(path: valid.path),
          ],
          cancellation: DiscoveryCancellation(),
        ),
      );

      expect(_foundPaths(events), ['${valid.path}/ok.pdf']);
      final issues = events.whereType<PdfDiscoveryIssueEvent>().toList();
      expect(issues, hasLength(3));
      expect(issues.first.issue.path, '${tempDir.path}/nao_existe');
      expect(issues.last.issue.message, contains('inválido'));
    },
  );

  test('ignora arquivos com extensão PDF mas sem cabeçalho válido', () async {
    final dir = Directory('${tempDir.path}/falsos');
    await _touch('${dir.path}/real.pdf');
    await _touch('${dir.path}/falso.pdf', bytes: 'não é PDF'.codeUnits);

    final events = await _collect(
      const IoPdfDiscovery(),
      PdfDiscoveryRequest(
        directories: [DiscoveryDirectory(path: dir.path)],
        cancellation: DiscoveryCancellation(),
      ),
    );

    expect(_foundPaths(events), ['${dir.path}/real.pdf']);
  });

  test('limite zero encerra sem varrer arquivos', () async {
    final dir = Directory('${tempDir.path}/zero');
    await _touch('${dir.path}/a.pdf');

    final events = await _collect(
      const IoPdfDiscovery(),
      PdfDiscoveryRequest(
        directories: [DiscoveryDirectory(path: dir.path)],
        maxResults: 0,
        cancellation: DiscoveryCancellation(),
      ),
    );

    expect(_foundPaths(events), isEmpty);
    final completed = events.whereType<PdfDiscoveryCompletedEvent>().single;
    expect(completed.foundCount, 0);
  });
}
