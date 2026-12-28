import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:detium/features/annotations/data/in_memory_annotations_repository.dart';
import 'package:detium/features/annotations/domain/annotation.dart';
import 'package:detium/features/annotations/domain/annotations_controller.dart';
import 'package:detium/features/annotations/domain/annotations_repository.dart';
import 'package:detium/features/markings/domain/marking.dart';

class _DelayedLoadRepository implements AnnotationsRepository {
  _DelayedLoadRepository(this.initial);

  final List<Annotation> initial;
  final Completer<List<Annotation>> loadCompleter =
      Completer<List<Annotation>>();
  List<Annotation> saved = const [];

  @override
  Future<List<Annotation>> loadAll() => loadCompleter.future;

  @override
  Future<void> saveAll(List<Annotation> annotations) async {
    saved = List<Annotation>.of(annotations);
  }

  @override
  Future<void> close() async {}
}

void main() {
  group('Annotation', () {
    test('serializa e reconstrói preservando todos os campos', () {
      final annotation = Annotation(
        id: 'abc-1',
        documentPath: '/livros/estudo.pdf',
        documentName: 'estudo.pdf',
        name: 'Definição de entropia',
        description: 'Capítulo 3, segunda lei.',
        color: MarkingColor.blue,
        text: 'A entropia mede a desordem do sistema.',
        page: 12,
        createdAt: DateTime(2026, 12, 19, 14, 30),
      );

      final json = annotation.toJson();
      expect(json['createdAt'], annotation.createdAt.toIso8601String());
      expect(json['page'], 12);
      expect(json['description'], 'Capítulo 3, segunda lei.');
      expect(json['color'], 'blue');
      expect(Annotation.fromJson(json), annotation);
    });

    test('fromJson aceita anotações antigas sem descrição e cor', () {
      final annotation = Annotation.fromJson({
        'id': 'antiga',
        'documentPath': '/a.pdf',
        'documentName': 'a.pdf',
        'name': 'Nota antiga',
        'text': 'Trecho',
        'page': 2,
        'createdAt': '2026-12-19T14:30:00.000',
      });

      expect(annotation.description, '');
      expect(annotation.color, MarkingColor.yellow);
      expect(annotation.name, 'Nota antiga');
    });

    test('fromJson rejeita campos ausentes ou inválidos', () {
      expect(() => Annotation.fromJson({}), throwsFormatException);
      expect(
        () => Annotation.fromJson({
          'id': '1',
          'documentPath': '/a.pdf',
          'documentName': 'a.pdf',
          'name': 'Nota',
          'text': 'Trecho',
          'page': '1',
          'createdAt': '2026-12-19T14:30:00.000',
        }),
        throwsFormatException,
      );
      expect(
        () => Annotation.fromJson({
          'id': '1',
          'documentPath': '/a.pdf',
          'documentName': 'a.pdf',
          'name': 'Nota',
          'text': 'Trecho',
          'page': 1,
          'createdAt': 'data-invalida',
        }),
        throwsFormatException,
      );
    });
  });

  group('AnnotationsController', () {
    late InMemoryAnnotationsRepository repository;
    late DateTime now;
    late AnnotationsController controller;

    setUp(() {
      repository = InMemoryAnnotationsRepository();
      now = DateTime(2026, 12, 19, 14);
      controller = AnnotationsController(
        repository: repository,
        now: () => now,
      );
    });

    tearDown(() => controller.dispose());

    test('carrega vazio e sai do estado de loading', () async {
      expect(controller.isLoading, isTrue);
      await controller.load();
      expect(controller.isLoading, isFalse);
      expect(controller.annotations, isEmpty);
    });

    test('adiciona anotação, normaliza campos e persiste', () async {
      await controller.load();

      final annotation = await controller.add(
        documentPath: '/livros/estudo.pdf',
        documentName: 'estudo.pdf',
        name: '  Definição  ',
        description: '  Observação importante  ',
        color: MarkingColor.pink,
        text: '  Texto selecionado\ncom duas linhas  ',
        page: 0,
      );

      expect(annotation.name, 'Definição');
      expect(annotation.description, 'Observação importante');
      expect(annotation.color, MarkingColor.pink);
      expect(annotation.text, 'Texto selecionado\ncom duas linhas');
      expect(annotation.page, 1);
      expect(annotation.createdAt, now);
      expect(controller.annotations, [annotation]);
      expect(await repository.loadAll(), [annotation]);
    });

    test('atualiza título, descrição e cor e persiste', () async {
      await controller.load();
      final annotation = await controller.add(
        documentPath: '/a.pdf',
        documentName: 'a.pdf',
        name: 'Título antigo',
        description: 'Descrição antiga',
        color: MarkingColor.yellow,
        text: 'Trecho original',
        page: 3,
      );

      final updated = await controller.update(
        annotation.id,
        name: '  Título novo  ',
        description: '  Nova descrição  ',
        color: MarkingColor.green,
      );

      expect(updated, isNotNull);
      expect(updated!.id, annotation.id);
      expect(updated.name, 'Título novo');
      expect(updated.description, 'Nova descrição');
      expect(updated.color, MarkingColor.green);
      expect(updated.text, annotation.text);
      expect(updated.page, annotation.page);
      expect(updated.createdAt, annotation.createdAt);
      expect(controller.annotations, [updated]);
      expect(await repository.loadAll(), [updated]);
      expect(
        await controller.update(
          'inexistente',
          name: 'X',
          description: '',
          color: MarkingColor.yellow,
        ),
        isNull,
      );
    });

    test('ordena mais recentes primeiro, filtra e remove', () async {
      await controller.load();
      final first = await controller.add(
        documentPath: '/a.pdf',
        documentName: 'a.pdf',
        name: 'Primeira',
        text: 'A',
        page: 2,
      );
      now = now.add(const Duration(minutes: 5));
      final second = await controller.add(
        documentPath: '/b.pdf',
        documentName: 'b.pdf',
        name: 'Segunda',
        text: 'B',
        page: 3,
      );
      now = now.add(const Duration(minutes: 5));
      final third = await controller.add(
        documentPath: '/a.pdf',
        documentName: 'a.pdf',
        name: 'Terceira',
        text: 'C',
        page: 9,
      );

      expect(controller.annotations.map((a) => a.id), [
        third.id,
        second.id,
        first.id,
      ]);
      expect(controller.forDocument('/a.pdf').map((a) => a.id), [
        third.id,
        first.id,
      ]);
      expect(controller.forDocument('/outro.pdf'), isEmpty);

      await controller.remove(second.id);
      expect(controller.annotations.map((a) => a.id), [third.id, first.id]);
      expect((await repository.loadAll()).map((a) => a.id), [
        third.id,
        first.id,
      ]);
    });

    test('recupera anotações pelo caminho normalizado do documento', () async {
      await controller.load();
      final first = await controller.add(
        documentPath: '/livros/./a.pdf',
        documentName: 'a.pdf',
        name: 'Primeira',
        text: 'A',
        page: 2,
      );
      expect(controller.forDocument('/livros/a.pdf'), [first]);

      final second = await controller.add(
        documentPath: '/livros//a.pdf',
        documentName: 'a.pdf',
        name: 'Segunda',
        text: 'B',
        page: 3,
      );
      expect(second.documentPath, '/livros/./a.pdf');
      expect(controller.forDocument('/outro/../livros/a.pdf'), [second, first]);
      expect(controller.forDocument('/livros/b.pdf'), isEmpty);
    });

    test(
      'preserva anotações criadas enquanto o carregamento termina',
      () async {
        final delayed = _DelayedLoadRepository([
          Annotation(
            id: 'antiga',
            documentPath: '/a.pdf',
            documentName: 'a.pdf',
            name: 'Antiga',
            text: 'Antigo',
            page: 1,
            createdAt: DateTime(2026, 12, 1),
          ),
        ]);
        final other = AnnotationsController(
          repository: delayed,
          now: () => now,
        );
        addTearDown(other.dispose);

        final loading = other.load();
        final creating = other.add(
          documentPath: '/a.pdf',
          documentName: 'a.pdf',
          name: 'Nova',
          text: 'Novo',
          page: 4,
        );
        expect(other.annotations, hasLength(1));
        delayed.loadCompleter.complete(delayed.initial);
        final created = await creating;
        await loading;

        expect(other.annotations.map((a) => a.id), [created.id, 'antiga']);
        expect(other.isLoading, isFalse);
        expect(delayed.saved.map((a) => a.id), [created.id, 'antiga']);
      },
    );
  });
}
