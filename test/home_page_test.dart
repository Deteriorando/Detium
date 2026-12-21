import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:detium/core/platform/app_platform.dart';
import 'package:detium/features/history/data/in_memory_history_repository.dart';
import 'package:detium/features/history/domain/reading_history.dart';
import 'package:detium/features/history/domain/reading_history_entry.dart';
import 'package:detium/features/home/presentation/home_page.dart';
import 'package:detium/features/viewer/domain/pdf_selection.dart';
import 'package:detium/features/viewer/presentation/viewer_page.dart';
import 'package:detium/features/home/presentation/widgets/recent_book_tile.dart';

void main() {
  group('formatLastOpened', () {
    final now = DateTime(2026, 12, 18, 12);

    test('períodos recentes em português', () {
      expect(
        formatLastOpened(now.subtract(const Duration(seconds: 20)), now: now),
        'agora mesmo',
      );
      expect(
        formatLastOpened(now.subtract(const Duration(minutes: 1)), now: now),
        'há 1 minuto',
      );
      expect(
        formatLastOpened(now.subtract(const Duration(minutes: 15)), now: now),
        'há 15 minutos',
      );
      expect(
        formatLastOpened(now.subtract(const Duration(hours: 1)), now: now),
        'há 1 hora',
      );
      expect(
        formatLastOpened(now.subtract(const Duration(days: 1)), now: now),
        'há 1 dia',
      );
      expect(
        formatLastOpened(now.subtract(const Duration(days: 8)), now: now),
        'há 1 semana',
      );
    });

    test('datas antigas viram dd/mm/aaaa', () {
      expect(formatLastOpened(DateTime(2026, 1, 5), now: now), '05/01/2026');
    });
  });

  testWidgets('Home lista recentes, retoma pelo item e permite remover', (
    WidgetTester tester,
  ) async {
    final repository = InMemoryReadingHistoryRepository();
    var now = DateTime(2026, 12, 18, 10);
    final history = ReadingHistory(repository: repository, now: () => now);
    addTearDown(history.dispose);
    await history.load();

    await history.recordOpened(
      path: '/tmp/alfa.pdf',
      name: 'Alfa.pdf',
      pageCount: 10,
      pageNumber: 1,
    );
    now = now.add(const Duration(minutes: 1));
    await history.recordOpened(
      path: '/tmp/beta.pdf',
      name: 'Beta.pdf',
      pageCount: 12,
      pageNumber: 7,
    );
    await history.updateProgress(
      path: '/tmp/alfa.pdf',
      pageNumber: 5,
      pageCount: 10,
    );

    ReadingHistoryEntry? opened;
    await tester.pumpWidget(
      MaterialApp(
        home: HomePage(
          history: history,
          onOpenPdf: () async => null,
          onOpenRecent: (entry) async {
            opened = entry;
            return null;
          },
        ),
      ),
    );

    expect(find.text('Alfa.pdf'), findsOneWidget);
    expect(find.text('Beta.pdf'), findsOneWidget);
    expect(find.textContaining('Página 5 de 10'), findsOneWidget);
    expect(find.textContaining('Página 7 de 12'), findsOneWidget);

    await tester.tap(find.text('Alfa.pdf'));
    await tester.pumpAndSettle();
    expect(opened?.path, '/tmp/alfa.pdf');
    expect(opened?.resumePage, 5);

    expect(find.byTooltip('Remover do histórico'), findsNWidgets(2));
    await tester.tap(find.byTooltip('Remover do histórico').at(1));
    await tester.pump();

    expect(find.text('Alfa.pdf'), findsNothing);
    expect(find.text('Beta.pdf'), findsOneWidget);
  });

  testWidgets('Home no celular oculta o caminho interno dos recentes', (
    WidgetTester tester,
  ) async {
    setDebugAppPlatformFamily(AppPlatformFamily.mobile);
    addTearDown(() => setDebugAppPlatformFamily(null));

    final history = ReadingHistory(
      repository: InMemoryReadingHistoryRepository(),
    );
    addTearDown(history.dispose);
    await history.load();
    await history.recordOpened(
      path: '/data/data/com.deteriorando.detium/cache/file.pdf',
      name: 'Livro.pdf',
      pageCount: 10,
      pageNumber: 3,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HomePage(
          history: history,
          onOpenPdf: () async => null,
          onOpenRecent: (_) async => null,
        ),
      ),
    );

    expect(find.text('Livro.pdf'), findsOneWidget);
    expect(
      find.text('/data/data/com.deteriorando.detium/cache/file.pdf'),
      findsNothing,
    );
    expect(find.textContaining('Página 3 de 10'), findsOneWidget);
  });

  testWidgets('Home bloqueia enquanto aguarda seleção e mostra o erro', (
    WidgetTester tester,
  ) async {
    final history = ReadingHistory(
      repository: InMemoryReadingHistoryRepository(),
    );
    addTearDown(history.dispose);
    await history.load();

    final completer = Completer<String?>();
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: HomePage(
          history: history,
          onOpenPdf: () {
            calls++;
            return completer.future;
          },
          onOpenRecent: (_) async => null,
        ),
      ),
    );

    await tester.tap(find.text('Abrir PDF'));
    await tester.pump();

    expect(calls, 1);
    expect(find.text('Aguardando seleção de arquivo…'), findsOneWidget);
    expect(find.byType(ModalBarrier), findsWidgets);

    // Toques repetidos não disparam outra seleção enquanto está bloqueado.
    await tester.tap(find.text('Abrir PDF'), warnIfMissed: false);
    await tester.pump();
    expect(calls, 1);

    completer.complete('Arquivo não encontrado.');
    await tester.pumpAndSettle();

    expect(find.text('Aguardando seleção de arquivo…'), findsNothing);
    expect(find.text('Arquivo não encontrado.'), findsOneWidget);
  });

  testWidgets('Viewer bloqueia na seleção e só troca após validação', (
    WidgetTester tester,
  ) async {
    final completer = Completer<PdfSelectionResult>();
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: PdfViewerPage(
          initialSelection: const PdfSelectionSuccess(
            name: 'sumido.pdf',
            path: '/caminho/que/nao/existe.pdf',
          ),
          pickPdf: () {
            calls++;
            return completer.future;
          },
        ),
      ),
    );
    // Deixa a verificação assíncrona do arquivo terminar antes de renderizar.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();

    expect(find.textContaining('Arquivo não encontrado'), findsOneWidget);
    await tester.tap(find.text('Abrir outro PDF'));
    await tester.pump();

    expect(calls, 1);
    expect(find.text('Aguardando seleção de arquivo…'), findsOneWidget);
    await tester.tap(find.text('Abrir outro PDF'), warnIfMissed: false);
    await tester.pump();
    expect(calls, 1);

    completer.complete(const PdfSelectionFailure('O arquivo PDF está vazio.'));
    await tester.pumpAndSettle();

    expect(find.text('Aguardando seleção de arquivo…'), findsNothing);
    expect(find.text('O arquivo PDF está vazio.'), findsOneWidget);
    // Continua no erro anterior, sem tentar renderizar um documento inválido.
    expect(find.textContaining('Arquivo não encontrado'), findsOneWidget);
  });
}
