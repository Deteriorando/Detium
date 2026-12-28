import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:detium/features/markings/data/json_markings_repository.dart';
import 'package:detium/features/markings/domain/marking.dart';
import 'package:detium/features/markings/domain/markings_controller.dart';
import 'package:detium/features/markings/domain/markings_repository.dart';
import 'package:detium/features/markings/domain/marking_comparison.dart';
import 'package:detium/features/markings/domain/marking_geometry.dart';

Marking _marking({
  String id = 'm1',
  String documentPath = '/livros/a.pdf',
  MarkingMode mode = MarkingMode.free,
  String? annotationId,
  int page = 2,
  DateTime? createdAt,
}) {
  return Marking(
    id: id,
    documentPath: documentPath,
    documentName: 'a.pdf',
    mode: mode,
    annotationId: annotationId,
    text: 'Trecho marcado',
    page: page,
    color: MarkingColor.yellow,
    spans: [
      MarkingSpan(
        page: page,
        rects: const [MarkingRect(left: 10, top: 100, right: 50, bottom: 90)],
      ),
    ],
    createdAt: createdAt ?? DateTime(2026, 12, 19, 14, 30),
  );
}

void main() {
  test('Marking serializa e reconstrói preservando todos os campos', () {
    final marking = _marking(
      mode: MarkingMode.annotation,
      annotationId: 'a1',
      page: 4,
    );

    final json =
        jsonDecode(jsonEncode(marking.toJson())) as Map<String, dynamic>;
    final decoded = Marking.fromJson(json);

    expect(decoded, marking);
    expect(decoded.mode, MarkingMode.annotation);
    expect(decoded.isLinkedToAnnotation, isTrue);
    expect(decoded.firstPage, 4);
    expect(decoded.spans.single.rects.single.left, 10);
  });

  test('Marking valida o modo e cai no amarelo para cor desconhecida', () {
    final json = _marking().toJson();
    json['color'] = 'cor-inexistente';
    final decoded = Marking.fromJson(Map<String, dynamic>.from(json));
    expect(decoded.color, MarkingColor.yellow);

    final invalidMode = Map<String, dynamic>.from(json);
    invalidMode['mode'] = 'outro';
    expect(() => Marking.fromJson(invalidMode), throwsFormatException);
  });

  test('Marking expõe vermelho, cinza e ciano com serialização estável', () {
    const expected = {
      MarkingColor.red: 'Vermelho',
      MarkingColor.gray: 'Cinza',
      MarkingColor.cyan: 'Ciano',
    };
    for (final entry in expected.entries) {
      expect(entry.key.label, entry.value);
      expect(MarkingColor.fromJson(entry.key.name), entry.key);
      final json = Map<String, dynamic>.from(_marking().toJson())
        ..['color'] = entry.key.name;
      expect(Marking.fromJson(json).color, entry.key);
    }
  });

  test(
    'Marking verifica caractere a caractere se a seleção já está marcada',
    () {
      final existing = _marking(); // texto "Trecho marcado", página 2
      const baseRect = MarkingRect(left: 10, top: 100, right: 50, bottom: 90);

      bool matches(String text, {MarkingRect? rect, int page = 2}) {
        return isSelectionAlreadyMarked(
          text: text,
          spans: [
            MarkingSpan(page: page, rects: [rect ?? baseRect]),
          ],
          existing: [existing],
        );
      }

      expect(matches('Trecho marcado'), isTrue);
      expect(matches('  Trecho\nmarcado  '), isTrue);
      // Seleção sem geometria não é considerada duplicada.
      expect(
        isSelectionAlreadyMarked(
          text: 'Trecho marcado',
          spans: const [MarkingSpan(page: 2, rects: [])],
          existing: [existing],
        ),
        isFalse,
      );
      // Trecho menor dentro da mesma área também já está coberto.
      expect(
        isSelectionAlreadyMarked(
          text: 'Trecho',
          spans: const [
            MarkingSpan(
              page: 2,
              rects: [MarkingRect(left: 10, top: 100, right: 30, bottom: 90)],
            ),
          ],
          existing: [existing],
        ),
        isTrue,
      );
      // Um caractere diferente invalida a comparação.
      expect(matches('Trecho marcada'), isFalse);
      // Mesma palavra em outra posição ainda pode ser marcada.
      expect(
        matches(
          'Trecho marcado',
          rect: const MarkingRect(left: 60, top: 100, right: 100, bottom: 90),
        ),
        isFalse,
      );
      // Mesma área em outra página não é a mesma parte do texto.
      expect(matches('Trecho marcado', page: 3), isFalse);
    },
  );

  test('subtractMarkedAreas ignora os quadrados já marcados da seleção', () {
    final existing = _marking(); // página 2, retângulo 10..50 x 90..100

    // Seleção começa no trecho marcado e avança para a direita.
    final right = subtractMarkedAreas(
      selection: const [
        MarkingSpan(
          page: 2,
          rects: [MarkingRect(left: 10, top: 100, right: 80, bottom: 90)],
        ),
      ],
      existing: [existing],
    );
    expect(right, hasLength(1));
    expect(right.single.rects, const [
      MarkingRect(left: 50, top: 100, right: 80, bottom: 90),
    ]);

    // Seleção cobre os dois lados do trecho marcado: sobram duas faixas.
    final both = subtractMarkedAreas(
      selection: const [
        MarkingSpan(
          page: 2,
          rects: [MarkingRect(left: 0, top: 100, right: 80, bottom: 90)],
        ),
      ],
      existing: [existing],
    );
    expect(both.single.rects, hasLength(2));
    expect(both.single.rects, const [
      MarkingRect(left: 0, top: 100, right: 10, bottom: 90),
      MarkingRect(left: 50, top: 100, right: 80, bottom: 90),
    ]);

    // Toda a seleção já está marcada: nada resta para pintar.
    final covered = subtractMarkedAreas(
      selection: const [
        MarkingSpan(
          page: 2,
          rects: [MarkingRect(left: 10, top: 100, right: 50, bottom: 90)],
        ),
      ],
      existing: [existing],
    );
    expect(covered, isEmpty);
  });

  test(
    'unmarkedSpans só remove áreas de marcações do mesmo documento',
    () async {
      final controller = MarkingsController(repository: _DelayedRepository([]));
      addTearDown(controller.dispose);
      await controller.load();
      await controller.add(
        documentPath: '/doc/a.pdf',
        documentName: 'a.pdf',
        mode: MarkingMode.free,
        text: 'Trecho marcado',
        page: 2,
        spans: const [
          MarkingSpan(
            page: 2,
            rects: [MarkingRect(left: 10, top: 100, right: 50, bottom: 90)],
          ),
        ],
      );

      const selection = [
        MarkingSpan(
          page: 2,
          rects: [MarkingRect(left: 10, top: 100, right: 80, bottom: 90)],
        ),
      ];
      final sameDoc = controller.unmarkedSpans(
        documentPath: '/doc/a.pdf',
        spans: selection,
      );
      expect(sameDoc.single.rects, const [
        MarkingRect(left: 50, top: 100, right: 80, bottom: 90),
      ]);

      final otherDoc = controller.unmarkedSpans(
        documentPath: '/doc/b.pdf',
        spans: selection,
      );
      expect(otherDoc.single.rects, const [
        MarkingRect(left: 10, top: 100, right: 80, bottom: 90),
      ]);
    },
  );

  test(
    'removeMatchingFreeMarking alterna livre e preserva marcação vinculada',
    () async {
      final controller = MarkingsController(repository: _DelayedRepository([]));
      addTearDown(controller.dispose);
      await controller.load();
      const spans = [
        MarkingSpan(
          page: 2,
          rects: [MarkingRect(left: 10, top: 100, right: 50, bottom: 90)],
        ),
      ];
      final free = await controller.add(
        documentPath: '/doc/a.pdf',
        documentName: 'a.pdf',
        mode: MarkingMode.free,
        text: 'Trecho marcado',
        page: 2,
        spans: spans,
      );
      final linked = await controller.add(
        documentPath: '/doc/a.pdf',
        documentName: 'a.pdf',
        mode: MarkingMode.annotation,
        annotationId: 'a1',
        text: 'Outro trecho',
        page: 2,
        spans: spans,
      );

      // Só considera correspondência exata dos caracteres.
      expect(
        controller.matchingMarking(
          documentPath: '/doc/a.pdf',
          text: 'Trecho',
          spans: spans,
        ),
        isNull,
      );
      expect(
        controller.matchingMarking(
          documentPath: '/doc/a.pdf',
          text: 'Trecho marcado',
          spans: spans,
        ),
        free,
      );

      // Marcação livre é removida ao marcar o mesmo trecho de novo.
      expect(
        await controller.removeMatchingFreeMarking(
          documentPath: '/doc/a.pdf',
          text: 'Trecho marcado',
          spans: spans,
        ),
        isTrue,
      );
      expect(controller.markings.map((m) => m.id), isNot(contains(free.id)));

      // Marcação vinculada à anotação não é removida por aqui.
      expect(
        await controller.removeMatchingFreeMarking(
          documentPath: '/doc/a.pdf',
          text: 'Outro trecho',
          spans: spans,
        ),
        isFalse,
      );
      expect(controller.markings.map((m) => m.id), contains(linked.id));
      await controller.flush();
    },
  );

  test(
    'MarkingsController.isAlreadyMarked considera só o documento atual',
    () async {
      final repository = _DelayedRepository([]);
      final controller = MarkingsController(repository: repository);
      addTearDown(controller.dispose);
      await controller.load();
      await controller.add(
        documentPath: '/doc/a.pdf',
        documentName: 'a.pdf',
        mode: MarkingMode.free,
        text: 'Trecho marcado',
        page: 2,
        spans: const [
          MarkingSpan(
            page: 2,
            rects: [MarkingRect(left: 10, top: 100, right: 50, bottom: 90)],
          ),
        ],
      );

      const spans = [
        MarkingSpan(
          page: 2,
          rects: [MarkingRect(left: 10, top: 100, right: 50, bottom: 90)],
        ),
      ];
      expect(
        controller.isAlreadyMarked(
          documentPath: '/doc/a.pdf',
          text: 'Trecho marcado',
          spans: spans,
        ),
        isTrue,
      );
      expect(
        controller.isAlreadyMarked(
          documentPath: '/doc/b.pdf',
          text: 'Trecho marcado',
          spans: spans,
        ),
        isFalse,
      );
    },
  );

  test(
    'MarkingsController recupera e limpa marcações pelo caminho normalizado',
    () async {
      final controller = MarkingsController(repository: _DelayedRepository([]));
      addTearDown(controller.dispose);
      await controller.load();
      final first = await controller.add(
        documentPath: '/doc/dir/../a.pdf',
        documentName: 'a.pdf',
        mode: MarkingMode.free,
        text: 'Primeiro trecho',
        page: 1,
        spans: const [],
      );
      final second = await controller.add(
        documentPath: '/doc//a.pdf',
        documentName: 'a.pdf',
        mode: MarkingMode.free,
        text: 'Segundo trecho',
        page: 2,
        spans: const [],
      );
      final other = await controller.add(
        documentPath: '/doc/b.pdf',
        documentName: 'b.pdf',
        mode: MarkingMode.free,
        text: 'Outro documento',
        page: 1,
        spans: const [],
      );

      expect(second.documentPath, '/doc/dir/../a.pdf');
      expect(controller.forDocument('/doc/./a.pdf'), [second, first]);
      expect(controller.entriesForDocument('/doc/a.pdf'), hasLength(2));

      expect(await controller.removeForDocument('/doc/a.pdf'), 2);
      expect(controller.entriesForDocument('/doc/a.pdf'), isEmpty);
      expect(controller.forDocument('/doc/b.pdf'), [other]);
    },
  );

  test('Marking ignora retângulos inválidos sem perder o trecho válido', () {
    final json = _marking().toJson();
    json['spans'] = [
      {
        'page': 2,
        'rects': [
          {'left': 10, 'top': 100, 'right': 50, 'bottom': 90},
          {'left': 50, 'top': 90, 'right': 10, 'bottom': 100},
          {'left': 'x', 'top': 1, 'right': 2, 'bottom': 0},
        ],
      },
    ];

    final decoded = Marking.fromJson(Map<String, dynamic>.from(json));

    expect(decoded.spans.single.rects, hasLength(1));
    expect(decoded.spans.single.rects.single, isA<MarkingRect>());
  });

  test(
    'MarkingsController ordena, filtra, remove e persiste em JSON',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'detium_markings_test_',
      );
      addTearDown(() => dir.delete(recursive: true));
      final repository = JsonMarkingsRepository(baseDirectory: dir.path);
      var clock = DateTime(2026, 1, 1, 12);
      final controller = MarkingsController(
        repository: repository,
        now: () => clock,
      );
      addTearDown(controller.dispose);
      await controller.load();

      final free = await controller.add(
        documentPath: '/doc/a.pdf',
        documentName: 'a.pdf',
        mode: MarkingMode.free,
        text: '  Primeiro trecho  ',
        page: 1,
        spans: const [
          MarkingSpan(
            page: 1,
            rects: [MarkingRect(left: 1, top: 10, right: 5, bottom: 8)],
          ),
        ],
      );
      clock = clock.add(const Duration(minutes: 1));
      final linked = await controller.add(
        documentPath: '/doc/a.pdf',
        documentName: 'a.pdf',
        mode: MarkingMode.annotation,
        annotationId: 'anotacao-1',
        text: 'Segundo trecho',
        page: 2,
        spans: const [],
      );
      clock = clock.add(const Duration(minutes: 1));
      final outro = await controller.add(
        documentPath: '/doc/b.pdf',
        documentName: 'b.pdf',
        mode: MarkingMode.free,
        text: 'Outro documento',
        page: 3,
        spans: const [],
      );
      await controller.flush();

      expect(controller.markings.map((m) => m.id), [
        outro.id,
        linked.id,
        free.id,
      ]);
      expect(controller.markings.first.documentPath, '/doc/b.pdf');
      expect(free.text, 'Primeiro trecho');
      expect(controller.forDocument('/doc/a.pdf'), hasLength(2));
      expect(controller.forAnnotation('anotacao-1'), [linked]);

      await controller.updateColorForAnnotation(
        'anotacao-1',
        MarkingColor.pink,
      );
      await controller.flush();
      expect(
        controller.forAnnotation('anotacao-1').single.color,
        MarkingColor.pink,
      );
      expect(
        controller.markings.singleWhere((m) => m.id == free.id).color,
        MarkingColor.yellow,
      );
      expect(
        controller.markings.singleWhere((m) => m.id == outro.id).color,
        MarkingColor.yellow,
      );

      await controller.removeByAnnotationId('anotacao-1');
      await controller.flush();
      expect(controller.forAnnotation('anotacao-1'), isEmpty);
      expect(controller.markings, hasLength(2));

      final saved = await repository.loadAll();
      expect(saved, hasLength(2));
      expect(saved.map((m) => m.id), isNot(contains(linked.id)));
    },
  );

  test(
    'MarkingsController preserva marcações criadas durante a carga',
    () async {
      final repository = _DelayedRepository([_marking(id: 'antiga')]);
      final controller = MarkingsController(repository: repository);
      addTearDown(controller.dispose);

      final loading = controller.load();
      final nova = await controller.add(
        documentPath: '/livros/a.pdf',
        documentName: 'a.pdf',
        mode: MarkingMode.free,
        text: 'Nova',
        page: 1,
        spans: const [],
      );
      await loading;
      await controller.flush();

      expect(controller.markings, contains(nova));
      expect(controller.markings.map((m) => m.id), contains('antiga'));
      expect(await repository.loadAll(), hasLength(2));
    },
  );

  test('gerencia registros problemáticos e limpa somente o documento atual', () async {
    final dir = await Directory.systemTemp.createTemp('detium_markings_raw_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/markings/markings.json');
    await file.parent.create(recursive: true);
    await file.writeAsString(
      jsonEncode({
        'version': 1,
        'markings': [
          _marking(id: 'a-valida').toJson(),
          {'id': 'a-quebrada', 'documentPath': '/livros/a.pdf', 'page': 'x'},
          {'documentPath': '/livros/a.pdf'},
          _marking(id: 'b-valida', documentPath: '/livros/b.pdf').toJson(),
          {'outro': 'documento desconhecido'},
        ],
      }),
    );
    final repository = JsonMarkingsRepository(baseDirectory: dir.path);
    final controller = MarkingsController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();

    final aEntries = controller.entriesForDocument('/livros/a.pdf');
    expect(aEntries, hasLength(3));
    expect(aEntries.where((e) => e.isProblematic), hasLength(2));
    expect(controller.entriesForDocument('/livros/b.pdf'), hasLength(1));

    // Remove individualmente um registro sem id válido pela chave da entrada.
    final semId = aEntries.firstWhere((e) => e.id == null);
    expect(await controller.removeEntry(semId.key), isTrue);
    await controller.flush();
    expect(controller.entriesForDocument('/livros/a.pdf'), hasLength(2));

    // Limpeza em lote remove apenas o documento atual, inclusive problemáticos.
    expect(await controller.removeForDocument('/livros/a.pdf'), 2);
    await controller.flush();
    expect(controller.entriesForDocument('/livros/a.pdf'), isEmpty);
    expect(controller.entriesForDocument('/livros/b.pdf'), hasLength(1));
    expect(controller.entries, hasLength(2));

    final reloaded = MarkingsController(repository: repository);
    addTearDown(reloaded.dispose);
    await reloaded.load();
    expect(reloaded.entriesForDocument('/livros/a.pdf'), isEmpty);
    expect(reloaded.forDocument('/livros/b.pdf').single.id, 'b-valida');
    expect(
      reloaded.entries.map((e) => e.json?['outro']),
      contains('documento desconhecido'),
    );
  });
}

/// Repositório de teste com leitura atrasada, usado só para simular a corrida
/// entre a carga inicial e a criação de uma marcação.
class _DelayedRepository implements MarkingsRepository {
  _DelayedRepository(List<Marking> initial) : _markings = List.of(initial);

  List<Marking> _markings;

  @override
  Future<List<Marking>> loadAll() async {
    await Future<void>.delayed(const Duration(milliseconds: 10));
    return List.of(_markings);
  }

  @override
  Future<void> saveAll(List<Marking> markings) async {
    _markings = List.of(markings);
  }

  @override
  Future<void> close() async {}
}
