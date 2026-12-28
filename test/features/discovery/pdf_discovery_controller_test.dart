import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:detium/features/discovery/domain/pdf_discovery.dart';
import 'package:detium/features/discovery/domain/pdf_discovery_controller.dart';
import 'package:detium/features/library/data/in_memory_library_repository.dart';
import 'package:detium/features/library/domain/library_controller.dart';
import 'package:detium/features/library/domain/library_file_inspector.dart';

class _FakeInspector implements LibraryFileInspector {
  @override
  Future<LibraryFileMetadata?> inspect(String path) async => null;

  @override
  Future<String?> hash(String path) async => null;
}

class _FakeDiscovery implements PdfDiscovery {
  _FakeDiscovery(this.events);

  final List<PdfDiscoveryEvent> events;
  PdfDiscoveryRequest? lastRequest;

  @override
  Stream<PdfDiscoveryEvent> discover(PdfDiscoveryRequest request) {
    lastRequest = request;
    return Stream<PdfDiscoveryEvent>.fromIterable(events);
  }
}

DiscoveredPdf _pdf(String path, {int size = 10, DateTime? modifiedAt}) {
  return DiscoveredPdf(
    path: path,
    name: path.split('/').last,
    size: size,
    modifiedAt: modifiedAt ?? DateTime(2026, 1, 1),
  );
}

void main() {
  test(
    'deduplica resultados contra a biblioteca e não adiciona sozinho',
    () async {
      final library = LibraryController(
        repository: InMemoryLibraryRepository(),
        inspector: _FakeInspector(),
      );
      addTearDown(library.dispose);
      await library.load();
      await library.addDocument(
        path: '/docs/existente.pdf',
        name: 'existente.pdf',
      );

      final controller = PdfDiscoveryController(
        discovery: _FakeDiscovery([
          PdfFoundEvent(_pdf('/docs/existente.pdf')),
          PdfFoundEvent(_pdf('/docs/novo.pdf')),
          PdfFoundEvent(_pdf('/docs/../docs/novo.pdf')),
          PdfDiscoveryIssueEvent(
            const PdfDiscoveryIssue(
              path: '/sem-acesso',
              message: 'Sem permissão de acesso ao diretório.',
            ),
          ),
          const PdfDiscoveryCompletedEvent(foundCount: 1),
        ]),
        library: library,
      );
      addTearDown(controller.dispose);

      await controller.search([
        const DiscoveryDirectory(path: '/docs', recursive: true),
      ]);

      expect(controller.results.map((pdf) => pdf.path), ['/docs/novo.pdf']);
      expect(controller.issues.single.path, '/sem-acesso');
      expect(controller.isRunning, isFalse);
      expect(controller.hasSearched, isTrue);
      expect(library.documents.map((d) => d.path), ['/docs/existente.pdf']);

      await controller.addToLibrary(controller.results.single);

      expect(controller.results, isEmpty);
      expect(
        library.documents.map((d) => d.path),
        containsAll(['/docs/existente.pdf', '/docs/novo.pdf']),
      );
    },
  );

  test('cancelamento preserva resultados e sinaliza interrupção', () async {
    final library = LibraryController(
      repository: InMemoryLibraryRepository(),
      inspector: _FakeInspector(),
    );
    addTearDown(library.dispose);
    await library.load();

    final events = StreamController<PdfDiscoveryEvent>();
    final discovery = _ControlledDiscovery(events);
    final controller = PdfDiscoveryController(
      discovery: discovery,
      library: library,
    );
    addTearDown(controller.dispose);

    final search = controller.search([const DiscoveryDirectory(path: '/docs')]);
    events.add(PdfFoundEvent(_pdf('/docs/primeiro.pdf')));
    await Future<void>.delayed(Duration.zero);
    expect(controller.results, hasLength(1));

    controller.cancel();
    expect(controller.wasCancelled, isTrue);
    await events.close();
    await search;

    expect(controller.results.map((pdf) => pdf.name), ['primeiro.pdf']);
    expect(controller.wasCancelled, isTrue);
    expect(controller.error, isNull);
  });

  test('limita a busca a no máximo 100 PDFs', () async {
    final library = LibraryController(
      repository: InMemoryLibraryRepository(),
      inspector: _FakeInspector(),
    );
    addTearDown(library.dispose);
    await library.load();

    final discovery = _FakeDiscovery(const []);
    final controller = PdfDiscoveryController(
      discovery: discovery,
      library: library,
    );
    addTearDown(controller.dispose);

    expect(PdfDiscoveryRequest.defaultMaxResults, 100);
    expect(PdfDiscoveryRequest.maxAllowedResults, 100);

    await controller.search([const DiscoveryDirectory(path: '/docs')]);
    expect(discovery.lastRequest?.maxResults, 100);

    await controller.search([
      const DiscoveryDirectory(path: '/docs'),
    ], maxResults: 500);
    expect(discovery.lastRequest?.maxResults, 100);

    await controller.search([
      const DiscoveryDirectory(path: '/docs'),
    ], maxResults: 25);
    expect(discovery.lastRequest?.maxResults, 25);
  });

  test('limite atingido e limpeza dos resultados temporários', () async {
    final library = LibraryController(
      repository: InMemoryLibraryRepository(),
      inspector: _FakeInspector(),
    );
    addTearDown(library.dispose);
    await library.load();

    final controller = PdfDiscoveryController(
      discovery: _FakeDiscovery([
        PdfFoundEvent(_pdf('/docs/a.pdf')),
        const PdfDiscoveryCompletedEvent(foundCount: 1, limitReached: true),
      ]),
      library: library,
    );
    addTearDown(controller.dispose);

    await controller.search([const DiscoveryDirectory(path: '/docs')]);

    expect(controller.limitReached, isTrue);
    expect(controller.wasCancelled, isFalse);
    expect(controller.results, hasLength(1));

    controller.clear();
    expect(controller.hasSearched, isFalse);
    expect(controller.limitReached, isFalse);
    expect(controller.results, isEmpty);
  });
}

class _ControlledDiscovery implements PdfDiscovery {
  _ControlledDiscovery(this.controller);

  final StreamController<PdfDiscoveryEvent> controller;

  @override
  Stream<PdfDiscoveryEvent> discover(PdfDiscoveryRequest request) =>
      controller.stream;
}
