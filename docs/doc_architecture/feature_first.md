[← Voltar ao índice](../README.md)

# Arquitetura Feature-first

> **Status:** ✅ aplicada — features `home`, `history`, `library`, `discovery`, `annotations`, `markings`, `settings` e `viewer` vivem em `lib/features/`.

## Por que Feature-first

Organizar por **funcionalidade** (e não por tipo de arquivo) mantém tudo o que uma
feature precisa — tela, estado, widgets e regras — junto. Isso reduz o custo de
mudar uma área do app, evita pastas gigantes de "widgets" soltos e facilita extrair
ou testar uma feature isoladamente.

## Estrutura atual

```
lib/
├── main.dart                         # runApp(const DetiumApp())
├── app/
│   ├── app.dart                      # DetiumApp: composição, tema e ciclo de vida
│   └── controllers/
│       ├── app_pages_controller.dart # navegação Home ↔ Configurações ↔ Viewer
│       ├── annotations_markings_orchestrator.dart # fluxo anotações ↔ marcações
│       └── reading_history_recorder.dart # registro de abertura/progresso no histórico
├── core/
│   ├── database/
│   │   ├── app_database.dart         # SQLite em <suporte>/database/detium.db
│   │   └── app_database_schema.dart  # schema v2 compartilhado e migração incremental
│   ├── files/
│   │   ├── content_hash.dart         # SHA-256 incremental sob demanda
│   │   └── file_path_identity.dart   # normalização POSIX/Windows e nome do arquivo
│   ├── memory/
│   │   └── native_memory_trimmer.dart # malloc_trim(0) no Linux
│   ├── platform/
│   │   ├── app_capabilities.dart     # supportsPdfDiscovery (desktop Linux/Windows)
│   │   └── app_platform.dart         # detecção central desktop/mobile
│   ├── storage/
│   │   └── atomic_file.dart          # escrita atômica (tmp + rename) dos JSONs
│   └── widgets/
│       ├── blocking_wait_overlay.dart
│       ├── floating_message.dart
│       └── waiting_messages.dart
├── mobile/                           # apresentação/adaptadores exclusivos de celular
│   ├── annotations/
│   │   ├── mobile_annotations_overlay.dart # folha inferior com puxador
│   │   └── mobile_annotations_panel.dart   # painel compacto de anotações
│   └── platform/
│       └── mobile_database_factory.dart    # fábrica nativa do sqflite
└── features/
    ├── annotations/
    │   ├── data/
    │   │   ├── annotations_repository_factory.dart
    │   │   ├── in_memory_annotations_repository.dart
    │   │   └── json_annotations_repository.dart
    │   ├── domain/
    │   │   ├── annotation.dart
    │   │   ├── annotations_controller.dart
    │   │   └── annotations_repository.dart
    │   └── presentation/widgets/
    │       ├── annotation_card.dart
    │       ├── annotation_name_dialog.dart
    │       ├── annotations_list.dart      # compartilhado desktop/mobile
    │       └── annotations_panel.dart
    ├── discovery/
    │   ├── data/
    │   │   ├── directory_picker.dart        # escolher diretório (file_picker)
    │   │   ├── io_pdf_discovery.dart        # varredura dart:io (Linux/Windows)
    │   │   └── pdf_discovery_factory.dart   # cria serviço somente se suportado
    │   └── domain/
    │       ├── discovery_directory.dart
    │       ├── pdf_discovery.dart
    │       └── pdf_discovery_controller.dart
    ├── home/
    │   └── presentation/
    │       ├── home_page.dart
    │       └── widgets/
    │           ├── card_rail.dart
    │           ├── discovered_pdf_card.dart
    │           ├── library_document_card.dart
    │           ├── pdf_square_card.dart
    │           └── recent_book_tile.dart
    ├── history/
    │   ├── data/
    │   │   ├── history_repository_factory.dart
    │   │   ├── in_memory_history_repository.dart
    │   │   └── sqlite_history_repository.dart
    │   └── domain/
    │       ├── reading_history.dart
    │       ├── reading_history_entry.dart
    │       └── reading_history_repository.dart
    ├── library/
    │   ├── data/
    │   │   ├── in_memory_library_repository.dart
    │   │   ├── io_library_file_inspector.dart
    │   │   ├── library_repository_factory.dart
    │   │   └── sqlite_library_repository.dart
    │   └── domain/
    │       ├── library_controller.dart
    │       ├── library_document.dart
    │       ├── library_file_inspector.dart
    │       └── library_repository.dart
    ├── markings/
    │   ├── data/
    │   │   ├── json_markings_repository.dart
    │   │   └── markings_repository_factory.dart
    │   └── domain/
    │       ├── marking.dart
    │       ├── marking_comparison.dart
    │       ├── marking_coordinator.dart
    │       ├── marking_geometry.dart
    │       ├── marking_overlay.dart
    │       ├── markings_controller.dart
    │       └── markings_repository.dart
    ├── settings/
    │   ├── data/
    │   │   ├── json_settings_repository.dart
    │   │   └── settings_repository_factory.dart
    │   ├── domain/
    │   │   ├── app_settings.dart
    │   │   ├── settings_controller.dart
    │   │   ├── settings_options.dart
    │   │   └── settings_repository.dart
    │   └── presentation/
    │       ├── settings_page.dart
    │       ├── viewer_settings_page.dart
    │       └── widgets/
    │           ├── app_settings_view.dart
    │           ├── settings_section.dart
    │           ├── viewer_settings_view.dart
    │           ├── general_settings/
    │           │   ├── appearance_settings.dart
    │           │   ├── debug_metrics_settings.dart
    │           │   ├── debug_settings.dart
    │           │   ├── discovery_settings.dart
    │           │   └── viewer_entry_settings.dart
    │           └── viewer_settings/
    │               ├── advanced_selection_settings.dart
    │               ├── blur_settings.dart
    │               ├── context_menu_settings.dart
    │               ├── document_start_settings.dart
    │               ├── highlight_settings.dart
    │               ├── mouse_scroll_settings.dart
    │               ├── planned_options_settings.dart
    │               ├── selection_handle_settings.dart
    │               └── transparency_settings.dart
    └── viewer/
        ├── data/
        │   └── pdf_file_picker.dart  # seletor + validações do PDF
        ├── domain/
        │   ├── overlay_appearance.dart
        │   ├── pdf_engine.dart
        │   ├── pdf_selection.dart
        │   ├── pdf_tool.dart
        │   ├── selection_behavior.dart
        │   ├── selection_handle_shape.dart
        │   ├── performance/performance_metric.dart
        │   └── selection/
        │       ├── click_sequence.dart
        │       ├── selection_markup.dart
        │       └── text_selection_range.dart
        └── presentation/
            ├── viewer_page.dart
            ├── pdf_engine_provider.dart
            ├── input/
            │   ├── keyboard_zoom.dart
            │   └── pdf_viewer_key_handler.dart
            ├── render/
            │   ├── pdf_render_view.dart
            │   ├── pdf_render_view_listeners.dart
            │   ├── pdf_selection_handles.dart
            │   └── pdf_viewer_params.dart
            ├── performance/
            │   ├── performance_monitor.dart
            │   └── performance_panel.dart
            ├── selection/
            │   ├── pdf_selection_controller.dart
            │   ├── pdf_selection_menu.dart
            │   └── selection_context_menu_panel.dart
            └── widgets/
                ├── annotations_overlay.dart
                ├── floating_toolbar.dart
                ├── floating_toolbar_actions.dart
                ├── overlay_blur.dart
                ├── page_jump_card.dart
                ├── pdf_viewer_states.dart
                ├── toolbar_button.dart
                ├── toolbar_overlay.dart
                ├── viewer_app_bar.dart
                ├── viewer_app_bar_actions.dart
                ├── viewer_page_content.dart
                └── viewer_performance_overlay.dart
```

O `PdfEngine` não importa widgets nem o `file_picker`: depende apenas de
`foundation`, tipos do `pdfrx` e dos modelos de `domain/pdf_selection`. O
seletor/validações ficam em `data/pdf_file_picker.dart` e são chamados pela
apresentação antes de carregar. A apresentação lê/escuta a engine pelo
`PdfEngineProvider` (`of` assina; `read` lê sem assinar).

O `ReadingHistory` também não importa widgets: depende de `foundation` e do contrato
`ReadingHistoryRepository`. A fábrica `history/data/history_repository_factory.dart`
devolve o `SqliteReadingHistoryRepository` no desktop/mobile.

`LibraryController` depende apenas de `LibraryRepository` e
`LibraryFileInspector`, e `PdfDiscoveryController` depende do contrato
`PdfDiscovery` e de `LibraryController` — nenhum deles importa widgets.
`IoPdfDiscovery` usa `dart:io` somente em `features/discovery/data/` e é criado
por `createPdfDiscovery()` apenas quando `supportsPdfDiscovery` é verdadeiro.

### Fluxo entre features

- `app/app.dart` é a camada de composição: cria `ReadingHistory`,
  `AnnotationsController`, `MarkingsController`, `SettingsController`,
  `LibraryController` e (quando suportado) `PdfDiscoveryController`, monta os
  `ValueNotifier`s de preferências e delega o trabalho aos controladores de
  `app/controllers/`:
  - `AppPagesController` mantém o `Navigator`, abre configurações e só empurra a
    `PdfViewerPage` depois que o seletor devolve um `PdfSelectionSuccess` ou que um
    caminho recente, da biblioteca ou encontrado passa em `validatePdfPath`; ao
    abrir por caminho salvo, resolve a página inicial em
    `ReadingHistory.findByPath` (caminho normalizado). Os controllers de
    histórico, anotações, marcações e desenhos usam a mesma normalização de
    `core/files/file_path_identity.dart` para comparar o documento entre seções;
  - `AnnotationsMarkingsOrchestrator` cuida do diálogo de anotação, da criação da
    marcação vinculada, da alternância da marcação livre, da remoção em cascata e
    da pintura das marcações;
  - `ReadingHistoryRecorder` encaminha abertura e progresso do leitor para o
    `ReadingHistory` e cadastra o PDF aberto na biblioteca via
    `LibraryController.addFromPath`.
- O `viewer` não conhece o histórico nem a feature de anotações: expõe callbacks
  (`onDocumentOpened`, `onProgressChanged`) conectados ao `ReadingHistory`, e recebe
  do app um `AnnotationsPanelBuilder` e um `AnnotateSelectionCallback` genéricos.
  Assim o lápis na AppBar ativa/desativa a camada montada pelo app com
  `AnnotationsPanel` dentro do corpo abaixo da AppBar, e o item "Anotar" do menu de
  seleção só aparece quando o app injeta o callback de criação.
- A feature `annotations` mantém todos os seus widgets em
  `presentation/widgets/`; o controller e o repositório JSON são independentes do
  leitor. O `AnnotationsMarkingsOrchestrator` abre o `AnnotationNameDialog`, chama
  `AnnotationsController.add` e persiste via `JsonAnnotationsRepository` no
  diretório de suporte do app.
- A `home` conhece os domínios de `history` (`ReadingHistory`/`ReadingHistoryEntry`),
  `library` (`LibraryController`/`LibraryDocument`) e `discovery`
  (`PdfDiscoveryController`/`DiscoveredPdf`), mas não abre o `viewer` diretamente:
  recebe callbacks assíncronos `onOpenPdf`/`onOpenRecent`/
  `onOpenLibraryDocument`/`onOpenDiscoveredPdf` (`Future<String?>`, erro ou
  `null`) e mostra a espera bloqueante e o erro em card flutuante de aviso.
- O `viewer` também recebe um `PdfPicker` injetável; ao trocar de PDF, usa o mesmo
  fluxo bloqueante (seletor → validação → `PdfEngine.loadSelection`). O
  comportamento de seleção chega ao viewer como
  `ValueListenable<PdfSelectionBehavior>`, resolvido no `app/` com
  `viewerAdvancedSelection`, formato das alças e `isMobilePlatform` (que força
  a seleção avançada no celular). O `PdfRenderView` usa o comportamento para o
  menu compacto e para `buildSelectionHandle` sem checar plataforma.
- `core/database` cuida de abrir o SQLite e centraliza o schema compartilhado
  (`app_database_schema.dart`, versão 2, tabelas `reading_history` e `pdfs`) com
  migrações incrementais via `ALTER TABLE`, sem recriar tabelas ou apagar dados.
  As features `history` e `library` usam os mesmos helpers e o mesmo
  `detium.db`. `resolveAppDatabaseFactory` escolhe `sqflite` no Android/iOS
  (`mobile/platform/mobile_database_factory.dart`) e `sqflite_common_ffi` no
  desktop. `core/widgets` guarda widgets genéricos sem conhecer features
  (`BlockingWaitOverlay`); `core/files` guarda normalização de caminho e hash de
  conteúdo; `core/platform/app_capabilities.dart` centraliza
  `supportsPdfDiscovery`.
- A descoberta fica isolada da UI (`features/discovery/domain`) e da biblioteca;
  a `HomePage` só conversa com `PdfDiscoveryController` e com os callbacks do
  `app/`, sem importar `dart:io`. A configuração dos diretórios de pesquisa fica
  em `DiscoverySettings`, na tela geral de configurações, e só aparece quando
  `supportsPdfDiscovery` é verdadeiro. No Android `createPdfDiscovery()` retorna
  `null` e a Home mostra o estado indisponível sem controles de busca.
- A UI compartilhada se adapta quando a diferença é pequena (ex.: a barra
  flutuante rola horizontalmente em telas estreitas; `ViewerSettingsView`
  oculta no celular as seções específicas de desktop, mostra o switch
  **Seleção avançada** só no desktop e exibe as alças de seleção sempre no
  celular ou no desktop quando a seleção avançada está ligada). Quando o layout ou a interação
  divergem de verdade, o componente específico vai para `lib/mobile/` e é
  escolhido em um único ponto adaptativo: `PdfViewerPage` usa
  `MobileAnnotationsOverlay` no celular e `AnnotationsOverlay` no desktop;
  `AnnotationsMarkingsOrchestrator` monta `MobileAnnotationsPanel` ou
  `AnnotationsPanel`. Regras de negócio, controllers e repositórios continuam
  sempre em `features/`.

## Regras

- Uma feature não importa a `presentation` de outra; a composição fica em `app/`.
- `core/` não conhece features.
- Cada feature expõe um ponto de entrada de UI (ex.: `HomePage`, `PdfViewerPage`) e
  mantém seu estado em um `ChangeNotifier`/provider próprio.
- Se o renderizador for trocado de novo (ou virar próprio), esconder a biblioteca
  atrás de uma interface (`PdfRenderer`) no domínio para não vazar tipos externos.
- Todo acesso ao banco deve passar pelo repositório da feature; operações de disco
  não rodam na thread de UI.
- Detecção de plataforma usa apenas `isMobilePlatform`/`isDesktopPlatform`
  (`core/platform/app_platform.dart`) e capacidades específicas ficam em
  `core/platform/app_capabilities.dart` (hoje `supportsPdfDiscovery`); testes
  substituem a família com `setDebugAppPlatformFamily`. Não espalhar
  `Platform.isAndroid`/`Platform.isLinux` na UI.
- `lib/mobile/` só pode conter apresentação/adaptadores específicos de celular;
  domínio, controllers e persistência continuam compartilhados em `features/` e
  `core/`. Se um widget mobile precisar de dados da feature, ele reutiliza o
  controller/lista compartilhada (ex.: `AnnotationsList`).

## Features atuais

`annotations`, `markings` e `settings` seguem essa estrutura (`domain/`, `data/` e
`presentation/`), com a composição centralizada em `app/`:

```
features/
├── home/         # já existe
├── history/      # já existe
├── viewer/       # já existe
├── annotations/  # já existe
├── markings/     # já existe
└── settings/
    ├── domain/
    ├── data/
    └── presentation/
```

## Testes

Os testes espelham a estrutura de `lib/`:

```text
test/
├── app/                 # composição, navegação e orquestração
├── core/                # plataforma, storage, memória e widgets genéricos
├── features/
│   ├── annotations/
│   ├── history/
│   ├── home/
│   ├── markings/
│   ├── settings/
│   └── viewer/
├── mobile/              # painel/folha de anotações no celular
├── support/             # dublês compartilhados
└── fixtures/            # PDFs de teste (fora do bundle de produção)
```

Cobertura principal:

- `test/app/`: Home, bloqueio de seleção, navegação entre páginas, fluxo
  anotações/marcações/histórico e barra flutuante reagindo à engine.
- `test/core/`: detecção desktop/mobile, fábrica SQLite, escrita atômica dos
  JSONs, `malloc_trim` e mensagens flutuantes.
- `test/features/annotations/`: modelo/JSON, controller, persistência, card,
  painel, diálogo e injeção do painel via `DetiumApp`.
- `test/features/history/`: regras do histórico, schema SQLite, limite,
  persistência entre instâncias e fábrica em isolate.
- `test/features/home/`: recentes, retomada, remoção, datas e bloqueio de espera.
- `test/features/markings/`: modelo, geometria, comparação, controller e
  persistência JSON.
- `test/features/settings/`: preferências, persistência, telas separadas e
  aplicação do tema pelo `MaterialApp`.
- `test/features/viewer/`: engine, seletor, atalhos, seleção de texto, estados,
  parâmetros de pintura, performance e aparência dos overlays.
- `test/mobile/`: painel mobile, folha inferior e injeção no leitor Android.

Regras de negócio novas devem entrar como testes unitários de domínio, sem UI.
Os fixtures de PDF ficam em `test/fixtures/` e não são empacotados no app.
