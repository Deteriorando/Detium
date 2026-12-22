import 'package:flutter_test/flutter_test.dart';

import 'package:detium/features/library/data/in_memory_library_repository.dart';
import 'package:detium/features/library/domain/library_controller.dart';
import 'package:detium/features/library/domain/library_file_inspector.dart';

class _FakeInspector implements LibraryFileInspector {
  _FakeInspector({this.metadata = const {}, this.hashes = const {}});

  final Map<String, LibraryFileMetadata> metadata;
  final Map<String, String> hashes;
  int hashCalls = 0;

  @override
  Future<LibraryFileMetadata?> inspect(String path) async => metadata[path];

  @override
  Future<String?> hash(String path) async {
    hashCalls++;
    return hashes[path];
  }
}

void main() {
  test(
    'carrega, cadastra e filtra favoritos com os mesmos documentos',
    () async {
      final repository = InMemoryLibraryRepository();
      final library = LibraryController(
        repository: repository,
        inspector: _FakeInspector(),
        now: () => DateTime(2026, 12, 18, 10),
      );
      addTearDown(library.dispose);
      await library.load();

      final b = await library.addDocument(path: '/tmp/b.pdf', name: 'B.pdf');
      final a = await library.addDocument(path: '/tmp/a.pdf', name: 'A.pdf');

      expect(library.documents.map((d) => d.name), ['A.pdf', 'B.pdf']);
      expect(library.favorites, isEmpty);

      await library.toggleFavorite(b.id);
      await library.toggleFavorite(a.id);

      expect(library.favorites.map((d) => d.name), ['A.pdf', 'B.pdf']);
      expect(library.documents.length, 2);

      await library.toggleFavorite(b.id);
      expect(library.favorites.map((d) => d.name), ['A.pdf']);
      expect(library.documents.length, 2);
      expect(
        library.documents.firstWhere((d) => d.id == b.id).isFavorite,
        isFalse,
      );

      await library.close();
      expect((await repository.loadFavorites()).single.name, 'A.pdf');
    },
  );

  test(
    'addFromPath ignora arquivo inexistente e usa metadados reais',
    () async {
      final inspector = _FakeInspector(
        metadata: {
          '/tmp/livro.pdf': LibraryFileMetadata(
            size: 123,
            modifiedAt: DateTime(2026, 5, 6),
          ),
        },
      );
      final library = LibraryController(
        repository: InMemoryLibraryRepository(),
        inspector: inspector,
      );
      addTearDown(library.dispose);
      await library.load();

      expect(await library.addFromPath(path: '/tmp/sumiu.pdf'), isNull);
      final added = await library.addFromPath(path: '/tmp/livro.pdf');
      expect(added, isNotNull);
      expect(added!.name, 'livro.pdf');
      expect(added.fileSize, 123);
      expect(added.modifiedAt, DateTime(2026, 5, 6));
    },
  );

  test('não duplica documento pelo caminho normalizado', () async {
    final repository = InMemoryLibraryRepository();
    final library = LibraryController(
      repository: repository,
      inspector: _FakeInspector(),
    );
    addTearDown(library.dispose);
    await library.load();

    final first = await library.addDocument(
      path: '/tmp/dir/../livro.pdf',
      name: 'livro.pdf',
    );
    final second = await library.addDocument(
      path: '/tmp/livro.pdf',
      name: 'livro.pdf',
    );

    expect(second.id, first.id);
    expect(library.documents, hasLength(1));
    expect(await library.isDuplicate(path: '/tmp/livro.pdf'), isTrue);
    expect(await library.isDuplicate(path: '/tmp/outro.pdf'), isFalse);
  });

  test('deduplicação complementar usa metadados e confirma com hash', () async {
    final inspector = _FakeInspector(
      hashes: {
        '/tmp/original.pdf': 'abc123',
        '/tmp/renomeado.pdf': 'abc123',
        '/tmp/diferente.pdf': 'outro',
      },
    );
    final repository = InMemoryLibraryRepository();
    final library = LibraryController(
      repository: repository,
      inspector: inspector,
    );
    addTearDown(library.dispose);
    await library.load();

    await library.addDocument(
      path: '/tmp/original.pdf',
      name: 'original.pdf',
      fileSize: 500,
      modifiedAt: DateTime(2026, 1, 1),
    );
    expect(inspector.hashCalls, 0);

    expect(
      await library.isDuplicate(
        path: '/tmp/renomeado.pdf',
        fileSize: 500,
        modifiedAt: DateTime(2026, 1, 1),
      ),
      isTrue,
    );
    expect(inspector.hashCalls, 2);
    expect(library.documents.single.contentHash, 'abc123');

    // Metadados iguais não bastam: conteúdo diferente não é duplicado.
    expect(
      await library.isDuplicate(
        path: '/tmp/diferente.pdf',
        fileSize: 500,
        modifiedAt: DateTime(2026, 1, 1),
      ),
      isFalse,
    );
    expect(
      await library.isDuplicate(
        path: '/tmp/desconhecido.pdf',
        fileSize: 999,
        modifiedAt: DateTime(2026, 1, 1),
      ),
      isFalse,
    );
  });

  test('setFavorite não cria segundo registro', () async {
    final repository = InMemoryLibraryRepository();
    final library = LibraryController(
      repository: repository,
      inspector: _FakeInspector(),
    );
    addTearDown(library.dispose);
    await library.load();

    final document = await library.addDocument(
      path: '/tmp/a.pdf',
      name: 'A.pdf',
    );
    await library.setFavorite(document.id, favorite: true);
    expect(library.documents, hasLength(1));
    expect(library.favorites.single.id, document.id);
    expect(document.isFavorite, isFalse);
  });
}
