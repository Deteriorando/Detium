[← Voltar ao índice](../README.md)

# Arquitetura Feature-first

> **Status:** ✅ aplicada — features `home`, `history`, `annotations` e `viewer` vivem em `lib/features/`.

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
│   │   └── app_database.dart         # SQLite em <suporte>/database/detium.db (sqflite no mobile, FFI no desktop)
│   ├── platform/
│   │   └── app_platform.dart         # detecção central desktop/mobile
│   ├── storage/
│   │   └── atomic_file.dart          # escrita atômica (tmp + rename) dos JSONs
│   └── widgets/
│       ├── blocking_wait_overlay.dart # bloqueio modal de espera
│       └── waiting_messages.dart      # mensagens de espera
├── mobile/                           # código exclusivo de celular (Android/iOS)
│   ├── annotations/
│   │   ├── mobile_annotations_overlay.dart # folha inferior com puxador e fechar
│   │   └── mobile_annotations_panel.dart   # painel compacto de anotações
│   └── platform/
│       └── mobile_database_factory.dart    # fábrica nativa do sqflite
└── features/
    ├── annotations/
    │   ├── data/
    │   │   ├── annotations_repository_factory.dart # devolve JsonAnnotationsRepository
    │   │   ├── json_annotations_repository.dart    # <suporte>/annotations/annotations.json
    │   │   └── in_memory_annotations_repository.dart # testes
    │   ├── domain/
    │   │   ├── annotation.dart                     # modelo + JSON
    │   │   ├── annotations_controller.dart         # ChangeNotifier + fila de gravação
    │   │   └── annotations_repository.dart         # contrato de persistência
    │   └── presentation/
    │       └── widgets/
    │           ├── annotation_card.dart
    │           ├── annotation_name_dialog.dart
    │           └── annotations_panel.dart
    ├── home/
    │   └── presentation/
    │       ├── home_page.dart
    │       └── widgets/
    │           └── recent_book_tile.dart
    ├── history/
    │   ├── data/
    │   │   ├── history_repository_factory.dart   # devolve SqliteReadingHistoryRepository
    │   │   ├── sqlite_history_repository.dart
    │   │   └── in_memory_history_repository.dart # testes
    │   └── domain/
    │       ├── reading_history.dart              # ChangeNotifier
    │       ├── reading_history_entry.dart
    │       └── reading_history_repository.dart
    └── viewer/
        ├── data/                     # integração com plataforma
        │   └── pdf_file_picker.dart  # seletor + validações do PDF
        ├── domain/                   # regras, sem dependência de widgets
        │   ├── pdf_engine.dart       # PdfEngine (ChangeNotifier)
        │   ├── pdf_selection.dart    # resultado da seleção validada
        │   ├── marking_overlay.dart  # contrato de pintura das marcações
        │   ├── pdf_tool.dart         # enum PdfTool
        │   └── selection/
        │       ├── selection_markup.dart     # texto + geometria da seleção
        │       ├── click_sequence.dart       # contagem de cliques múltiplos
        │       └── text_selection_range.dart # linha/parágrafo por geometria
        └── presentation/             # UI da feature
            ├── viewer_page.dart
            ├── pdf_render_view.dart  # ciclo de vida, fonte e tema
            ├── pdf_viewer_params.dart # PdfViewerParams + pintura das marcações
            ├── pdf_viewer_key_handler.dart # teclado: zoom + seleção
            ├── pdf_engine_provider.dart
            ├── keyboard_zoom.dart    # atalhos Ctrl/Cmd + / - / 0
            ├── selection/
            │   ├── pdf_selection_controller.dart # seleção/cópia/atalhos de seleção
            │   └── pdf_selection_menu.dart # menu de contexto pt-BR
            └── widgets/
                ├── floating_toolbar.dart
                ├── pdf_viewer_states.dart
                ├── toolbar_button.dart
                ├── toolbar_overlay.dart # barra sobre o PDF
                └── viewer_app_bar.dart # AppBar do leitor
```

O `PdfEngine` não importa widgets nem o `file_picker`: depende apenas de
`foundation`, tipos do `pdfrx` e dos modelos de `domain/pdf_selection`. O
seletor/validações ficam em `data/pdf_file_picker.dart` e são chamados pela
apresentação antes de carregar. A apresentação lê/escuta a engine pelo
`PdfEngineProvider` (`of` assina; `read` lê sem assinar).

O `ReadingHistory` também não importa widgets: depende de `foundation` e do contrato
`ReadingHistoryRepository`. A fábrica `history/data/history_repository_factory.dart`
devolve o `SqliteReadingHistoryRepository` no desktop/mobile.

### Fluxo entre features

- `app/app.dart` é a camada de composição: cria `ReadingHistory`,
  `AnnotationsController`, `MarkingsController` e `SettingsController`, monta os
  `ValueNotifier`s de preferências e delega o trabalho aos controladores de
  `app/controllers/`:
  - `AppPagesController` mantém o `Navigator`, abre configurações e só empurra a
    `PdfViewerPage` depois que o seletor devolve um `PdfSelectionSuccess` ou que um
    caminho recente passa em `validatePdfPath`;
  - `AnnotationsMarkingsOrchestrator` cuida do diálogo de anotação, da criação da
    marcação vinculada, da alternância da marcação livre, da remoção em cascata e
    da pintura das marcações;
  - `ReadingHistoryRecorder` encaminha abertura e progresso do leitor para o
    `ReadingHistory`.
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
- A `home` conhece o domínio de `history` (`ReadingHistory`/`ReadingHistoryEntry`),
  mas não abre o `viewer` diretamente: recebe callbacks assíncronos
  `onOpenPdf`/`onOpenRecent` (`Future<String?>`, erro ou `null`) e mostra a espera
  bloqueante e o erro em card flutuante de aviso.
- O `viewer` também recebe um `PdfPicker` injetável; ao trocar de PDF, usa o mesmo
  fluxo bloqueante (seletor → validação → `PdfEngine.loadSelection`).
- `core/database` só cuida de abrir o SQLite; o schema da tabela fica na feature
  `history`. `resolveAppDatabaseFactory` escolhe `sqflite` no Android/iOS
  (`mobile/platform/mobile_database_factory.dart`) e `sqflite_common_ffi` no
  desktop. `core/widgets` guarda widgets genéricos sem conhecer features
  (`BlockingWaitOverlay`).
- A UI compartilhada se adapta quando a diferença é pequena (ex.: a barra
  flutuante rola horizontalmente em telas estreitas e `ViewerSettingsView` oculta
  as seções de menu de contexto/rolagem com mouse no celular). Quando o layout ou
  a interação divergem de verdade, o componente específico vai para `lib/mobile/`
  e é escolhido em um único ponto adaptativo: `PdfViewerPage` usa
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
  (`core/platform/app_platform.dart`); testes substituem a família com
  `setDebugAppPlatformFamily`. Não espalhar `Platform.isAndroid`/`Platform.isLinux`
  na UI.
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

- `test/widget_test.dart`: Home com histórico vazio, bloqueio/seleção que só entra no
  leitor após sucesso e barra flutuante reagindo à engine.
- `test/pdf_engine_test.dart`: estado inicial, troca de ferramenta, throttle de zoom,
  revisão do documento, abertura por caminho e segurança das ações sem documento.
- `test/home_page_test.dart`: lista de recentes, retomada, remoção, formatação de
  datas, bloqueio de espera na Home e no viewer.
- `test/pdf_file_picker_test.dart`: validações de caminho (existente, ausente,
  vazio e extensão).
- `test/reading_history_test.dart`: regras do histórico (ordem, limite, progresso,
  remoção e persistência).
- `test/sqlite_history_repository_test.dart`: pasta `database/`, schema, limite,
  persistência entre instâncias e uso da fábrica padrão em isolate.
- `test/keyboard_zoom_test.dart`: atalhos de zoom (`Ctrl/Cmd` + `+`/`-`/`0`),
  passos, limites, modificador e no-op sem documento.
- `test/text_selection_range_test.dart` e `test/pdf_selection_controller_test.dart`:
  seleção de linha/parágrafo por geometria, sequência de cliques e segurança das ações
  do controller sem documento.
- `test/pdf_viewer_states_test.dart`: estados de carregamento/vazio/erro do viewer.
- `test/annotations_controller_test.dart`: JSON do modelo, validações, carga/
  ordenação/filtro, adição/remoção, persistência e merge durante o carregamento.
- `test/json_annotations_repository_test.dart`: caminho e formato do arquivo JSON,
  persistência entre instâncias e tolerância a dados inválidos.
- `test/atomic_file_test.dart`: escrita atômica dos JSONs (criação, substituição e
  limpeza do temporário em caso de falha).
- `test/annotations_widget_test.dart`: card, painel (inclusive remoção pelo botão
  de lixeira), diálogo, botão de lápis ativando/desativando a camada abaixo da
  AppBar e injeção do painel via `DetiumApp`.
- `test/app_settings_test.dart`, `test/settings_controller_test.dart`,
  `test/json_settings_repository_test.dart` e `test/settings_page_test.dart`:
  preferências (padrões, JSON, persistência, restauração), telas separadas do app
  e do visualizador, botão de configuração no leitor e aplicação do tema pelo
  `MaterialApp`.
- Regras de negócio novas devem entrar como testes unitários de domínio, sem UI.
- `test/app_pages_controller_test.dart`, `test/annotations_markings_orchestrator_test.dart`
  e `test/reading_history_recorder_test.dart`: navegação entre páginas, validação
  de PDFs recentes e fluxo de anotações/marcações/histórico isolados do `app.dart`.
- `test/app_platform_test.dart`: classificação desktop/mobile e escolha da fábrica
  SQLite por plataforma.
- `test/mobile_annotations_test.dart`: painel mobile, folha inferior de anotações
  no leitor Android e injeção via `DetiumApp`.
