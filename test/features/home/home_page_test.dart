import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:detium/core/platform/app_platform.dart';
import 'package:detium/features/discovery/data/pdf_access.dart';
import 'package:detium/features/discovery/domain/pdf_discovery.dart';
import 'package:detium/features/discovery/domain/pdf_discovery_controller.dart';
import 'package:detium/features/discovery/domain/pdf_search_coordinator.dart';
import 'package:detium/features/discovery/presentation/pdf_search_settings.dart';
import 'package:detium/features/history/data/in_memory_history_repository.dart';
import 'package:detium/features/history/domain/reading_history.dart';
import 'package:detium/features/history/domain/reading_history_entry.dart';
import 'package:detium/features/home/presentation/home_page.dart';
import 'package:detium/features/home/presentation/widgets/card_rail.dart';
import 'package:detium/features/home/presentation/widgets/library_document_card.dart';
import 'package:detium/features/home/presentation/widgets/recent_book_tile.dart';
import 'package:detium/features/library/data/in_memory_library_repository.dart';
import 'package:detium/features/library/domain/library_controller.dart';
import 'package:detium/features/library/domain/library_document.dart';
import 'package:detium/features/library/domain/library_file_inspector.dart';
import 'package:detium/features/settings/domain/app_settings.dart';
import 'package:detium/features/settings/domain/settings_controller.dart';
import 'package:detium/features/settings/domain/settings_repository.dart';
import 'package:detium/features/viewer/domain/pdf_selection.dart';
import 'package:detium/features/viewer/presentation/viewer_page.dart';

class _HomeFakeInspector implements LibraryFileInspector {
  @override
  Future<LibraryFileMetadata?> inspect(String path) async => null;

  @override
  Future<String?> hash(String path) async => null;
}

class _HomeMemorySettingsRepository implements SettingsRepository {
  AppSettings? stored;

  @override
  Future<AppSettings?> load() async => stored;

  @override
  Future<void> save(AppSettings settings) async => stored = settings;

  @override
  Future<void> close() async {}
}

class _HomeFakeDiscovery implements PdfDiscovery {
  _HomeFakeDiscovery(this.events);

  final List<PdfDiscoveryEvent> events;
  final List<PdfDiscoveryRequest> requests = [];

  @override
  Stream<PdfDiscoveryEvent> discover(PdfDiscoveryRequest request) {
    requests.add(request);
    return Stream<PdfDiscoveryEvent>.fromIterable(events);
  }
}

Future<SettingsController> _homeSettingsController() async {
  final controller = SettingsController(
    repository: _HomeMemorySettingsRepository(),
  );
  await controller.load();
  return controller;
}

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

    await tester.ensureVisible(find.text('Alfa.pdf'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alfa.pdf'));
    await tester.pumpAndSettle();
    expect(opened?.path, '/tmp/alfa.pdf');
    expect(opened?.resumePage, 5);

    await tester.ensureVisible(find.byTooltip('Remover do histórico').at(1));
    await tester.pumpAndSettle();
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

  testWidgets(
    'Home exibe biblioteca, encontrados e favoritos em seções verticais',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final history = ReadingHistory(
        repository: InMemoryReadingHistoryRepository(),
      );
      addTearDown(history.dispose);
      await history.load();

      final library = LibraryController(
        repository: InMemoryLibraryRepository(),
        inspector: _HomeFakeInspector(),
      );
      addTearDown(library.dispose);
      await library.load();
      final beta = await library.addDocument(
        path: '/tmp/beta.pdf',
        name: 'Beta.pdf',
      );
      await library.addDocument(path: '/tmp/alfa.pdf', name: 'Alfa.pdf');
      await library.toggleFavorite(beta.id);

      final settings = await _homeSettingsController();
      addTearDown(settings.dispose);
      await settings.setPdfCardCornerRadius(18);

      LibraryDocument? opened;
      await tester.pumpWidget(
        MaterialApp(
          home: HomePage(
            history: history,
            library: library,
            settingsController: settings,
            onOpenPdf: () async => null,
            onOpenRecent: (_) async => null,
            onOpenLibraryDocument: (document) async {
              opened = document;
              return null;
            },
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Minha biblioteca'), findsOneWidget);
      expect(find.text('PDFs encontrados'), findsOneWidget);
      expect(find.text('Favoritos'), findsOneWidget);
      // Seções empilhadas verticalmente, sem abas.
      expect(find.byType(TabBar), findsNothing);

      final cards = tester
          .widgetList<LibraryDocumentCard>(find.byType(LibraryDocumentCard))
          .toList();
      expect(cards, hasLength(3));
      expect(cards.every((card) => card.cornerRadius == 18), isTrue);

      final rails = tester.widgetList<ListView>(
        find.descendant(
          of: find.byType(CardRail),
          matching: find.byType(ListView),
        ),
      );
      expect(rails, isNotEmpty);
      expect(
        rails.every((rail) => rail.scrollDirection == Axis.horizontal),
        isTrue,
      );

      await tester.tap(find.byTooltip('Adicionar aos favoritos'));
      await tester.pumpAndSettle();
      expect(library.favorites.map((document) => document.name), [
        'Alfa.pdf',
        'Beta.pdf',
      ]);

      await tester.ensureVisible(find.text('Alfa.pdf').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alfa.pdf').first);
      await tester.pumpAndSettle();
      expect(opened?.path, '/tmp/alfa.pdf');
    },
  );

  testWidgets(
    'Home alinha o título com a borda dos cartões e mantém as setas fora',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      setDebugAppPlatformFamily(AppPlatformFamily.mobile);
      addTearDown(() => setDebugAppPlatformFamily(null));

      final history = ReadingHistory(
        repository: InMemoryReadingHistoryRepository(),
      );
      addTearDown(history.dispose);
      await history.load();

      final library = LibraryController(
        repository: InMemoryLibraryRepository(),
        inspector: _HomeFakeInspector(),
      );
      addTearDown(library.dispose);
      await library.load();
      for (var index = 0; index < 4; index++) {
        await library.addDocument(
          path: '/tmp/documento-$index.pdf',
          name: 'Documento $index.pdf',
        );
      }

      await tester.pumpWidget(
        MaterialApp(
          home: HomePage(
            history: history,
            library: library,
            onOpenPdf: () async => null,
            onOpenRecent: (_) async => null,
            onOpenLibraryDocument: (_) async => null,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final titleRect = tester.getRect(find.text('Minha biblioteca'));
      final listRect = tester.getRect(
        find.descendant(
          of: find.byType(CardRail),
          matching: find.byType(ListView),
        ),
      );
      final firstCardRect = tester.getRect(
        find.byType(LibraryDocumentCard).first,
      );
      final previousRect = tester.getRect(
        find.byKey(const ValueKey('card-rail-previous')),
      );
      final nextRect = tester.getRect(
        find.byKey(const ValueKey('card-rail-next')),
      );

      expect(listRect.left, closeTo(titleRect.left, 0.01));
      expect(firstCardRect.left, closeTo(titleRect.left, 0.01));
      expect(previousRect.right, lessThan(listRect.left));
      expect(nextRect.left, greaterThan(listRect.right));
      expect(previousRect.left, greaterThanOrEqualTo(0));
      expect(nextRect.right, lessThanOrEqualTo(390));
      expect(
        find.descendant(
          of: find.byType(CardRail),
          matching: find.byKey(const ValueKey('card-rail-previous')),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('Home no Android desativada mostra como ativar a busca', (
    WidgetTester tester,
  ) async {
    setDebugAppPlatformFamily(AppPlatformFamily.mobile);
    addTearDown(() => setDebugAppPlatformFamily(null));

    final history = ReadingHistory(
      repository: InMemoryReadingHistoryRepository(),
    );
    addTearDown(history.dispose);
    await history.load();
    final library = LibraryController(
      repository: InMemoryLibraryRepository(),
      inspector: _HomeFakeInspector(),
    );
    addTearDown(library.dispose);
    await library.load();
    final settings = await _homeSettingsController();
    addTearDown(settings.dispose);
    final discovery = PdfDiscoveryController(
      discovery: _HomeFakeDiscovery(const []),
      library: library,
    );
    addTearDown(discovery.dispose);
    var openedSettings = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: HomePage(
          history: history,
          library: library,
          settingsController: settings,
          discoveryController: discovery,
          onOpenPdf: () async => null,
          onOpenRecent: (_) async => null,
          onOpenSettings: () => openedSettings++,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Minha biblioteca'), findsOneWidget);
    expect(find.text('PDFs encontrados'), findsOneWidget);
    expect(find.text('Favoritos'), findsOneWidget);
    expect(find.text('Busca automática desativada.'), findsOneWidget);
    expect(find.textContaining('Ative em Configurações'), findsOneWidget);
    expect(find.text('Diretórios de pesquisa'), findsNothing);
    expect(find.text('Pesquisar PDFs'), findsNothing);
    expect(find.byKey(const ValueKey('start-discovery-search')), findsNothing);
    expect(find.byKey(const ValueKey('add-discovery-directory')), findsNothing);

    final openSettings = find.byKey(const ValueKey('open-discovery-settings'));
    await tester.ensureVisible(openSettings);
    await tester.pumpAndSettle();
    await tester.tap(openSettings);
    await tester.pump();
    expect(openedSettings, 1);
  });

  testWidgets('Home no Android pesquisa no armazenamento do celular', (
    WidgetTester tester,
  ) async {
    setDebugAppPlatformFamily(AppPlatformFamily.mobile);
    addTearDown(() => setDebugAppPlatformFamily(null));
    final history = ReadingHistory(
      repository: InMemoryReadingHistoryRepository(),
    );
    addTearDown(history.dispose);
    await history.load();
    final library = LibraryController(
      repository: InMemoryLibraryRepository(),
      inspector: _HomeFakeInspector(),
    );
    addTearDown(library.dispose);
    await library.load();
    final settings = await _homeSettingsController();
    addTearDown(settings.dispose);
    await settings.setAutoPdfSearchEnabled(true);
    final fakeDiscovery = _HomeFakeDiscovery(const []);
    final discovery = PdfDiscoveryController(
      discovery: fakeDiscovery,
      library: library,
    );
    addTearDown(discovery.dispose);
    final coordinator = PdfSearchCoordinator(
      settings: settings,
      discovery: discovery,
      isAndroid: true,
      access: PdfAccess(isGranted: () async => true, request: () async => true),
    );
    addTearDown(coordinator.dispose);
    await tester.pump();

    await tester.pumpWidget(
      MaterialApp(
        home: PdfSearchScope(
          coordinator: coordinator,
          child: HomePage(
            history: history,
            library: library,
            settingsController: settings,
            discoveryController: discovery,
            onOpenPdf: () async => null,
            onOpenRecent: (_) async => null,
          ),
        ),
      ),
    );
    await tester.pump();

    final searchButton = find.byKey(const ValueKey('start-discovery-search'));
    expect(tester.widget<FilledButton>(searchButton).onPressed, isNotNull);
    await tester.tap(searchButton);
    await tester.pumpAndSettle();

    expect(fakeDiscovery.requests, isNotEmpty);
    for (final request in fakeDiscovery.requests) {
      expect(request.directories, PdfSearchCoordinator.androidDirectories);
    }
    expect(find.textContaining('Sem permissão'), findsNothing);
  });

  testWidgets('Home no Android mostra como reativar permissão revogada', (
    WidgetTester tester,
  ) async {
    setDebugAppPlatformFamily(AppPlatformFamily.mobile);
    addTearDown(() => setDebugAppPlatformFamily(null));
    final history = ReadingHistory(
      repository: InMemoryReadingHistoryRepository(),
    );
    addTearDown(history.dispose);
    await history.load();
    final library = LibraryController(
      repository: InMemoryLibraryRepository(),
      inspector: _HomeFakeInspector(),
    );
    addTearDown(library.dispose);
    await library.load();
    final settings = await _homeSettingsController();
    addTearDown(settings.dispose);
    final fakeDiscovery = _HomeFakeDiscovery(const []);
    final discovery = PdfDiscoveryController(
      discovery: fakeDiscovery,
      library: library,
    );
    addTearDown(discovery.dispose);
    var granted = false;
    final coordinator = PdfSearchCoordinator(
      settings: settings,
      discovery: discovery,
      isAndroid: true,
      access: PdfAccess(
        isGranted: () async => granted,
        request: () async => granted,
      ),
    );
    addTearDown(coordinator.dispose);
    await settings.setAutoPdfSearchEnabled(true);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));

    await tester.pumpWidget(
      MaterialApp(
        home: PdfSearchScope(
          coordinator: coordinator,
          child: HomePage(
            history: history,
            library: library,
            settingsController: settings,
            discoveryController: discovery,
            onOpenPdf: () async => null,
            onOpenRecent: (_) async => null,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.textContaining('Sem permissão'), findsOneWidget);
    expect(find.byKey(const ValueKey('restore-pdf-access')), findsOneWidget);
    expect(fakeDiscovery.requests, isEmpty);

    granted = true;
    final restore = find.byKey(const ValueKey('restore-pdf-access'));
    await tester.ensureVisible(restore);
    await tester.pumpAndSettle();
    await tester.tap(restore);
    await tester.pumpAndSettle();

    expect(find.textContaining('Sem permissão'), findsNothing);
    expect(fakeDiscovery.requests, hasLength(1));
  });

  testWidgets('Home desktop com busca automática sem pastas pede cadastro', (
    WidgetTester tester,
  ) async {
    setDebugAppPlatformFamily(AppPlatformFamily.desktop);
    addTearDown(() => setDebugAppPlatformFamily(null));
    final history = ReadingHistory(
      repository: InMemoryReadingHistoryRepository(),
    );
    addTearDown(history.dispose);
    await history.load();
    final library = LibraryController(
      repository: InMemoryLibraryRepository(),
      inspector: _HomeFakeInspector(),
    );
    addTearDown(library.dispose);
    await library.load();
    final settings = await _homeSettingsController();
    addTearDown(settings.dispose);
    await settings.setAutoPdfSearchEnabled(true);
    final discovery = PdfDiscoveryController(
      discovery: _HomeFakeDiscovery(const []),
      library: library,
    );
    addTearDown(discovery.dispose);
    final coordinator = PdfSearchCoordinator(
      settings: settings,
      discovery: discovery,
      isAndroid: false,
    );
    addTearDown(coordinator.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: PdfSearchScope(
          coordinator: coordinator,
          child: HomePage(
            history: history,
            library: library,
            settingsController: settings,
            discoveryController: discovery,
            onOpenPdf: () async => null,
            onOpenRecent: (_) async => null,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(
      find.textContaining('Cadastre uma pasta em Configurações'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey('start-discovery-search')),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets(
    'Home desktop pesquisa nos diretórios configurados e adiciona PDF',
    (WidgetTester tester) async {
      setDebugAppPlatformFamily(AppPlatformFamily.desktop);
      addTearDown(() => setDebugAppPlatformFamily(null));
      tester.view.physicalSize = const Size(1200, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final history = ReadingHistory(
        repository: InMemoryReadingHistoryRepository(),
      );
      addTearDown(history.dispose);
      await history.load();
      final library = LibraryController(
        repository: InMemoryLibraryRepository(),
        inspector: _HomeFakeInspector(),
      );
      addTearDown(library.dispose);
      await library.load();
      await library.addDocument(
        path: '/docs/existente.pdf',
        name: 'existente.pdf',
      );
      final settings = await _homeSettingsController();
      addTearDown(settings.dispose);
      await settings.addDiscoveryDirectory('/docs');
      final modified = DateTime(2026, 2, 3, 4, 5);
      final discovery = PdfDiscoveryController(
        discovery: _HomeFakeDiscovery([
          PdfFoundEvent(
            DiscoveredPdf(
              path: '/docs/existente.pdf',
              name: 'existente.pdf',
              size: 10,
              modifiedAt: modified,
            ),
          ),
          PdfFoundEvent(
            DiscoveredPdf(
              path: '/docs/novo.pdf',
              name: 'novo.pdf',
              size: 20,
              modifiedAt: modified,
            ),
          ),
          const PdfDiscoveryIssueEvent(
            PdfDiscoveryIssue(
              path: '/sem-acesso',
              message: 'Sem permissão de acesso ao diretório.',
            ),
          ),
          const PdfDiscoveryCompletedEvent(foundCount: 1, limitReached: true),
        ]),
        library: library,
      );
      addTearDown(discovery.dispose);

      DiscoveredPdf? opened;
      await tester.pumpWidget(
        MaterialApp(
          home: HomePage(
            history: history,
            library: library,
            settingsController: settings,
            discoveryController: discovery,
            onOpenPdf: () async => null,
            onOpenRecent: (_) async => null,
            onOpenDiscoveredPdf: (pdf) async {
              opened = pdf;
              return null;
            },
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Diretórios de pesquisa'), findsNothing);
      expect(
        find.byKey(const ValueKey('add-discovery-directory')),
        findsNothing,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('start-discovery-search')),
            )
            .onPressed,
        isNotNull,
      );

      await tester.tap(find.byKey(const ValueKey('start-discovery-search')));
      await tester.pumpAndSettle();

      expect(discovery.results.map((pdf) => pdf.name), ['novo.pdf']);
      expect(library.containsPath('/docs/novo.pdf'), isFalse);
      expect(
        find.textContaining('Limite máximo de 100 resultados atingido'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Sem permissão de acesso ao diretório'),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('novo.pdf'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('novo.pdf'));
      await tester.pumpAndSettle();
      expect(opened?.path, '/docs/novo.pdf');

      await tester.tap(find.byTooltip('Adicionar à biblioteca'));
      await tester.pumpAndSettle();
      expect(discovery.results, isEmpty);
      expect(library.containsPath('/docs/novo.pdf'), isTrue);
    },
  );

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
