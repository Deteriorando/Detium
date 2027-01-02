[← Voltar ao índice](../README.md)

# Configurações — implementação

> **Status:** ✅ implementado no desktop (Linux/Windows) e mobile (Android), incluindo as abas **Geral** e **Sobre**.

A feature `settings` segue o padrão feature-first (`domain/`, `data/` e
`presentation/`) e não depende de widgets nas regras nem do domínio de outras
features.

## Domínio

`lib/features/settings/domain/app_settings.dart` define:

- `AppThemeMode { system, light, dark }` — mapeado para `ThemeMode` no app.
- `AppAccentColor` — ARGB + rótulo da cor de destaque usada como semente do
  `ColorScheme`.
- `ViewerHighlightColor` — ARGB + rótulo da cor padrão do marca-texto. Os nomes
  coincidem com `MarkingColor` para permitir a conversão no `app/` sem criar
  dependência entre as features.
- `ViewerContextMenuPosition { followsPdf, fixedOnScreen }` — posição do menu
  de contexto da seleção: acompanha o PDF ou fica fixa na tela (padrão).
- `ViewerDrawingBarSide { left, right }` — lado da tela onde a barra vertical
  de pintura fica ancorada no celular (`DrawingBarSide` no viewer). `left` é o
  padrão e valores desconhecidos no JSON caem nele.
- `SelectionHandleShape { circular, triangular, square }` — formato das
  alças/indicadores de seleção de texto da seleção avançada
  (`PdfSelectionHandleShape` no viewer). `circular` é o padrão e valores
  desconhecidos no JSON caem nele.
- `TransparentComponent { floatingToolbar, performancePanel, selectionMenu,
  annotationsPanel }` — componentes flutuantes com transparência e desfoque
  ajustáveis; cada um guarda o rótulo, a transparência local padrão
  (`defaultTransparency`: 0.45, 0.05, 0.0 e 0.0) e o desfoque local padrão em
  pixels (`defaultBlur`: 16.0, 0.0, 0.0 e 0.0).
- `AppSettings` — objeto imutável com `copyWith`, `toJson`, `fromJson`,
  igualdade e hash. Campos desconhecidos ou inválidos caem nos padrões.
  Também guarda:
  - `pdfCardCornerRadius` — raio dos cantos dos cartões quadrados da Home,
    padrão 12.0 no intervalo fechado de 0.0 a 24.0 px (valores inválidos na
    leitura caem no padrão e o controller recusa valores fora da faixa);
  - `discoveryDirectories` — `List<DiscoveryDirectory>` em ordem de prioridade,
    validada/deduplicada por caminho normalizado preservando a ordem (o tipo
    `DiscoveryDirectory` é exportado por `app_settings.dart`);
  - `autoPdfSearchEnabled` — `bool`, padrão `false`; liga a busca automática de
    PDFs nas plataformas suportadas (no Android condicionada à permissão);
  - `viewerStartWithSelection` e `viewerOpenAnnotationsOnStart` — `bool`,
    padrão `false`, controlam a ferramenta inicial e o painel de anotações;
  - `viewerHighlightColor` — cor padrão do marca-texto; e
    `viewerChooseColorBeforeMarking` — `bool`, padrão `false`, pede a cor a
    cada nova marcação livre;
  - `viewerMouseScrollAmount` — distância da rolagem do mouse (0.1–1.0, padrão
    0.4);
  - `viewerDrawingBarSide` — `ViewerDrawingBarSide`, padrão `left`;
  - `selectionHandleShape` — `SelectionHandleShape`, padrão `circular`;
  - `viewerAdvancedSelection` — `bool`, padrão `false` (só tem efeito no
    desktop; no mobile a seleção avançada é sempre forçada). A leitura em JSON
    aceita a chave legada `mobileSelectionHandleShape` quando
    `selectionHandleShape` está ausente;
  - campos de depuração: `debugEnabled` (`false`), `debugRefreshIntervalMs`
    (1000), `debugShowFps`, `debugShowPageLoad`, `debugShowMemory` e
    `debugShowStorage` (todos `true` por padrão quando o modo está ligado).
  Para a transparência guarda `transparencyUseGlobal` (padrão `true`),
  `globalTransparency` (padrão 0.2) e `componentTransparency` (mapa com os
  valores locais já escolhidos). Três métodos resolvem o valor efetivo:
  `localTransparency(c)`, `transparencyOf(c)` (global ou local conforme o modo)
  e `opacityOf(c)` (`1 - transparencyOf(c)`). Para o desfoque guarda
  `blurUseGlobal` (padrão `false`), `globalBlur` (padrão 16.0) e
  `componentBlur` (mapa de pixels por componente) e expõe `localBlur(c)` e
  `blurOf(c)` (global ou local conforme o modo, usando o padrão do componente
  quando ausente).

`SettingsController` estende `ChangeNotifier`:

- `load()` carrega uma única vez e preserva o estado padrão em caso de erro.
- Cada `set...` atualiza o estado, notifica a interface e enfileira a gravação
  (`_writes`) para evitar escritas simultâneas.
- `setTransparencyUseGlobal`, `setGlobalTransparency` e
  `setComponentTransparency` alteram a transparência; os dois últimos recusam
  valores fora de 0.0–0.9 e arredondam para o passo de 5%.
- `setBlurUseGlobal` e `setGlobalBlur` alternam o modo global e ajustam o
  desfoque global (0–32 px, passo de 1 px).
- `setComponentBlur` altera o desfoque local de um componente e aplica a mesma
  faixa, passo e arredondamento.
- `setPdfCardCornerRadius` valida o raio no intervalo 0–24 px e persiste.
- `addDiscoveryDirectory`, `removeDiscoveryDirectory` e
  `setDiscoveryDirectoryRecursive` mantêm a lista de diretórios
  validada/deduplicada preservando a ordem e a recursividade individual.
- `setAutoPdfSearchEnabled` liga/desliga a busca automática de PDFs.
- `setViewerStartWithSelection`, `setViewerOpenAnnotationsOnStart`,
  `setViewerHighlightColor` e `setViewerChooseColorBeforeMarking` atualizam as
  preferências do leitor/marcações.
- `setViewerMouseScrollAmount` valida a faixa de rolagem; e
  `setViewerContextMenuPosition` altera a posição do menu de contexto.
- `setViewerDrawingBarSide` altera o lado da barra de pintura mobile;
- `setViewerAdvancedSelection` liga/desliga a seleção avançada no desktop;
- `setSelectionHandleShape` altera o formato das alças de seleção.
- `setDebugEnabled`, `setDebugRefreshIntervalMs`, `setDebugShowFps`,
  `setDebugShowPageLoad`, `setDebugShowMemory` e `setDebugShowStorage` controlam
  o painel de desempenho com validação de intervalo e faixas.
- `reset()` aplica `const AppSettings()` e persiste.
- `flush()`/`close()` aguardam as gravações; `dispose()` fecha o repositório.

## Dados

`JsonSettingsRepository` grava em
`<suporte do app>/settings/settings.json`:

```json
{
  "version": 1,
  "settings": {
    "themeMode": "dark",
    "accentColor": "teal",
    "pdfCardCornerRadius": 12.0,
    "discoveryDirectories": [
      {"path": "/home/usuario/Documentos", "recursive": true}
    ],
    "autoPdfSearchEnabled": false,
    "selectionHandleShape": "circular",
    "viewerAdvancedSelection": false,
    "viewerDrawingBarSide": "left",
    "viewerStartWithSelection": true,
    "viewerOpenAnnotationsOnStart": false,
    "viewerHighlightColor": "yellow",
    "viewerChooseColorBeforeMarking": false,
    "viewerMouseScrollAmount": 0.4,
    "viewerContextMenuPosition": "fixedOnScreen",
    "transparencyUseGlobal": false,
    "globalTransparency": 0.2,
    "componentTransparency": {
      "floatingToolbar": 0.45,
      "annotationsPanel": 0.1
    },
    "blurUseGlobal": false,
    "globalBlur": 16.0,
    "componentBlur": {
      "floatingToolbar": 16.0,
      "annotationsPanel": 4.0
    },
    "debugEnabled": false,
    "debugRefreshIntervalMs": 1000,
    "debugShowFps": true,
    "debugShowPageLoad": true,
    "debugShowMemory": true,
    "debugShowStorage": true
  }
}
```

A leitura aceita o objeto aninhado em `settings` ou o formato plano e ignora
arquivos vazios/corrompidos. Configurações antigas com
`mobileSelectionHandleShape` continuam sendo lidas e migram para
`selectionHandleShape` na próxima gravação. A gravação é atômica
(`core/storage/atomic_file.dart`: arquivo `.tmp` + `rename`), preservando o JSON
anterior se a escrita falhar. `createSettingsRepository()` é a fábrica usada em
produção.

## Apresentação

São duas telas independentes:

- `SettingsPage` — título **Configurações** com `TabBar` de duas abas
  (`DefaultTabController`): **Geral** e **Sobre**.
  - Aba **Geral** (`AppSettingsView`): `SegmentedButton` de tema, `ChoiceChip`s
    de cor de destaque, slider **Arredondamento dos cartões de PDF** (0–24 px,
    padrão 12 px), seção `PdfSearchSettings` **Busca automática de PDFs**
    (Android/Linux/Windows, com confirmação/permissão no Android), seção
    `DiscoverySettings` **Diretórios de pesquisa** (visível só quando
    `supportsPdfDiscovery` e fora do mobile; caminho manual, seletor de pasta,
    subpastas e remoção), atalho **Configurações do visualizador**, seção
    **Atualizações** (quando há `UpdateController`: versão atual e
    **Verificar atualizações**), depuração e botão **Restaurar padrões**. O
    atalho empurra `ViewerSettingsPage` com o mesmo controlador e
    `pickDirectory` é repassado de `DetiumApp`/`AppPagesController` até a seção
    de diretórios.
  - Aba **Sobre** (`AppInformationSettings`): disponível no desktop e no
    mobile, mostra a versão instalada (lida do `UpdateController` quando
    disponível e, como alternativa, de `PackageInfo`), o criador e um texto
    editável definido em `AppInformation.aboutTemplate`, com as variáveis
    `{{app}}`, `{{version}}`, `{{creator}}` e `{{platform}}`.
- `ViewerSettingsPage` — título **Configurações do visualizador**, corpo
  `ViewerSettingsView`: `SwitchListTile`s de abertura, a seção desktop
  **Seleção de texto** com o switch **Seleção avançada**
  (`viewerAdvancedSelection`), `SegmentedButton` de
  `viewerContextMenuPosition` (**Segue o PDF** / **Fixo na tela**, exibido no
  desktop quando a seleção avançada está desligada), `Slider` de
  `viewerMouseScrollAmount` (0.1 a 1.0, passo 0.1, padrão 0.4), `ChoiceChip`s
  de cor do marca-texto, a seção mobile **Barra de pintura**
  (`SegmentedButton` Esquerda/Direita), a seção **Alças de seleção de texto**
  (`SegmentedButton` Circular/Triangular/Quadrada, sempre no celular e no
  desktop quando a seleção avançada está ligada), a seção **Transparência dos
  componentes** (switch `transparency-use-global` e sliders
  `transparency-global` ou `transparency-<componente>`), a seção **Desfoque
  dos componentes** (switch `blur-use-global` e sliders `blur-global` ou
  `blur-<componente>`, 0–32 px, passo de 1 px) e a seção de recursos futuros.
  No celular (`isMobilePlatform`), as seções **Seleção de texto**, **Menu de
  contexto** e **Rolagem com o mouse** são ocultas por serem específicas de
  desktop; a seleção avançada é considerada sempre ativa sem switch.

As seções ficam em `presentation/widgets/`:

- `general_settings/`: `appearance_settings.dart`, `discovery_settings.dart`,
  `viewer_entry_settings.dart`, `app_information_settings.dart`,
  `debug_settings.dart`, `debug_metrics_settings.dart`. A busca automática usa
  `PdfSearchSettings` de `features/discovery/presentation/` e a seção de
  atualizações é interna de `app_settings_view.dart`.
- `viewer_settings/`: `document_start_settings.dart`,
  `advanced_selection_settings.dart`, `context_menu_settings.dart`,
  `mouse_scroll_settings.dart`, `highlight_settings.dart`,
  `selection_handle_settings.dart`, `drawing_bar_settings.dart`,
  `transparency_settings.dart`, `blur_settings.dart` e
  `planned_options_settings.dart`.

Cada tela envolve o conteúdo em um `ListenableBuilder` para refletir as
mudanças do controlador. A Home expõe o botão `open-settings` na AppBar, e o
`ViewerAppBar` expõe o botão `viewer-settings`; os dois callbacks são ligados no
`app/` para empurrar a rota correspondente com o mesmo controlador.

## Integração com o app

`DetiumApp` cria (ou recebe por injeção) o `SettingsController` e:

- envolve o `MaterialApp` em `ListenableBuilder`, aplicando
  `ColorScheme.fromSeed` claro/escuro e `themeMode`; a cor destaque Cinza usa
  `DynamicSchemeVariant.fidelity` para manter a paleta neutra (o `tonalSpot`
  padrão força croma e transformaria o cinza em ciano);
- passa `viewerStartWithSelection` e `viewerOpenAnnotationsOnStart` ao
  `PdfViewerPage`, além de `onOpenViewerSettings` para abrir a tela separada
  pelo botão do leitor;
- expõe `PdfSearchCoordinator` via `PdfSearchScope` (quando há descoberta e
  plataforma suportada) e `UpdateController` via `UpdateScope` (quando há
  atualização automática suportada), para que Home e Configurações acessem os
  serviços sem acoplamento direto;
- cria/injeta `DrawingController` e o disponibiliza ao leitor por
  `DrawingScope`, com os traços persistidos em JSON por documento;
- espelha `viewerMouseScrollAmount` em um `ValueNotifier<double>` injetado no
  `PdfViewerPage`; o `PdfRenderView` escuta esse notifier e atualiza
  `PdfViewerParams.scrollByMouseWheel` sem recarregar o documento;
- espelha `viewerContextMenuPosition` em um `ValueNotifier<bool>` injetado no
  `PdfViewerPage`/`PdfRenderView`; o menu de contexto acompanha o PDF quando
  ativo ou congela a âncora na tela por sessão, sem recarregar o documento;
- espelha a aparência efetiva (transparência e desfoque) em um
  `ValueNotifier<ViewerOverlayAppearance>` injetado no `PdfViewerPage` (barra,
  painel de desempenho e menu de seleção) e repassa `opacityOf`/`blurOf` do
  painel de anotações ao `AnnotationsPanel` dentro de um `ListenableBuilder` no
  builder do painel;
- converte `ViewerDrawingBarSide` em `DrawingBarSide` e espelha em um
  `ValueNotifier` injetado no leitor; no mobile a `DrawingBar` vertical fica
  centralizada verticalmente no lado esquerdo (padrão) ou direito da área do
  PDF, mantendo o desktop com a barra horizontal acima da toolbar;
- resolve o `PdfSelectionBehavior` com
  `PdfSelectionBehavior.resolve(advancedSelection: ..., forceAdvanced:
  isMobilePlatform, handleShape: ...)` e espelha em um
  `ValueNotifier<PdfSelectionBehavior>` injetado no leitor. O `PdfRenderView`
  usa esse comportamento para o menu compacto, para o
  `buildSelectionHandle` e para a sobreposição `PdfSelectionHandleOverlay`
  (mouse/caneta/seleção por teclado, usando as mesmas alças e
  `setTextSelectionPointRange`); com a seleção avançada desligada no desktop,
  `handleShape` é nulo e o desenho padrão do pdfrx é mantido;
- converte `ViewerHighlightColor` para `MarkingColor` ao criar marcações e, com
  **Escolher cor antes de marcar** desligada, também ao pintar as marcações
  livres;
- delega a apresentação do diálogo de atualização ao
  `UpdatePromptCoordinator`, mantendo o `UpdateController` e o download fora da
  árvore de widgets.
- sincroniza todas essas projeções em `ViewerSettingsBindings`, e resolve tema
  e modo de tema em `app_theme.dart` (`buildAppTheme`/`appThemeMode`).

`PdfViewerPage` aplica as opções no `initState` (`PdfEngine.setTool` e
`ValueNotifier<bool> _isAnnotationsOpen`). O `PdfRenderView` monta o
`PdfViewerParams` com `PdfViewerScrollInteractionDelegateProviderPhysics`
(rolagem/zoom do mouse e trackpad animados por decaimento exponencial) e
`scrollByMouseWheel` vindo das configurações, escalado por
`mouseScrollSpeedScale = 3.0` (assim 40% = 1.2 no pdfrx e 100% = 3.0). As AppBars da Home e do leitor usam
`colorScheme.primary/onPrimary`, então a cor de destaque escolhida aparece em
toda a interface.

## Transparência dos componentes

### Regra de resolução

```text
transparencyUseGlobal == true   →  transparência = globalTransparency
transparencyUseGlobal == false  →  transparência = componentTransparency[c]
                                                   ?? c.defaultTransparency
opacidade do fundo = 1 - transparência
```

Os valores locais persistem mesmo com o modo global ligado; só deixam de ser
usados. A igualdade e o hash de `AppSettings` comparam o valor local *efetivo*
(com o padrão aplicado), então um mapa vazio e um mapa com os valores padrão são
considerados iguais e não geram gravação desnecessária.

### Fluxo até a interface

O leitor (`features/viewer`) não depende do domínio de configurações. Por isso o
`app/` converte as preferências em `ViewerOverlayAppearance` (opacidade e
desfoque de barra, painel de desempenho e menu de seleção) e os entrega por
`ValueListenable`, no mesmo padrão de `mouseScrollAmount` e
`contextMenuFollowsPdf`:

| Componente | Como recebe a aparência | Aplicação |
|---|---|---|
| `FloatingToolbar` | `ToolbarOverlay(opacity:, blur:)` dentro de um `ValueListenableBuilder` na `PdfViewerPage` | `Colors.black.withValues(alpha: opacity)` no fundo e `OverlayBlur(blur:)` ao redor da pílula |
| `PerformancePanel` | `opacity:`/`blur:` dentro de um `ValueListenableBuilder` na `ViewerPerformanceOverlay` | `colorScheme.surface.withValues(alpha: opacity)` no card e `OverlayBlur(blur:)` no fundo arredondado |
| Menu de seleção | `PdfRenderView.overlayAppearance` lido em `_buildContextMenu` → `buildPdfSelectionContextMenu(opacity:, blur:)` | `surfaceContainerHigh.withValues(alpha: opacity)` no `Material` e `OverlayBlur(blur:, borderRadius:)` no conteúdo |
| `AnnotationsPanel` | `opacity:`/`blur:` passados pelo `_buildAnnotationsPanel` do `app/` | `colorScheme.surface.withValues(alpha: opacity)` no `Material` e `OverlayBlur(blur:)` no conteúdo |

O menu de seleção lê os valores no momento em que é construído, então a mudança
só aparece no próximo menu aberto. Sem `overlayAppearance` injetado (por exemplo
em testes de widget), o leitor usa `ViewerOverlayAppearance()` com a aparência
original: 0.55/16 px na barra, 0.95/0 px no painel de desempenho, 1.0/0 px no
menu de seleção e 1.0/0 px no painel de anotações.

### Limitações

- O desfoque é aplicado por `BackdropFilter` em cada componente; valores altos
  aumentam o custo de composição em áreas grandes (especialmente o painel de
  anotações).
- O painel de desempenho tinha opacidade fixa de 0.94; o padrão local passou a
  ser 5% de transparência (0.95), por causa do passo de 5% do slider.

## Desfoque dos componentes

O desfoque pode ser global ou local por componente e persiste em
`blurUseGlobal`, `globalBlur` e `componentBlur`:

```text
blurUseGlobal == true   →  desfoque = globalBlur
blurUseGlobal == false  →  desfoque = componentBlur[c] ?? c.defaultBlur
```

O modo global começa desligado (`blurUseGlobal = false`) para preservar o
padrão por componente; ao ligá-lo, o valor inicial é 16 px. Os valores locais
persistem mesmo com o modo global ligado e voltam a valer ao desligá-lo. Valores
fora de 0–32 px (global ou local) são ignorados na leitura do JSON e recusados
pelo controller. Como na transparência, igualdade e hash de `AppSettings`
comparam o valor local *efetivo*, então um mapa vazio e um mapa com os padrões
são iguais.

O widget compartilhado `OverlayBlur` só cria `BackdropFilter` quando o desfoque
é maior que zero; com 0 px o componente mantém apenas a opacidade configurada.
Quando há desfoque, o filtro é sempre recortado: `ClipRRect` com o raio
informado nos componentes arredondados (barra, painel de desempenho, menu de
seleção) ou `ClipRect` nos retangulares (painel de anotações), evitando que o
blur ultrapasse a forma e apareça como um quadrado nas bordas.

## Testes

| Arquivo | Cobertura |
|---|---|
| `test/features/settings/app_settings_test.dart` | Padrões, `copyWith`, JSON completo, tolerância a campos inválidos, desfoque global/local, arredondamento dos cartões, diretórios de descoberta (ordem/deduplicação), busca automática, escolha de cor antes de marcar, seleção avançada, alça de seleção e migração da chave legada, rótulos |
| `test/features/settings/settings_controller_test.dart` | Carga, alterações com notificação/persistência, no-op sem mudança, desfoque global/local, raio dos cartões, diretórios (adicionar/remover/recursividade), busca automática, seleção avançada, alça de seleção e restauração dos padrões |
| `test/features/settings/json_settings_repository_test.dart` | Caminho do arquivo, formato, persistência entre instâncias, arquivo vazio/corrompido e formato plano |
| `test/features/settings/settings_page_test.dart` | Tela geral (abas Geral e Sobre, tema, cor, arredondamento dos cartões, restaurar, depuração, aba Sobre no desktop e no mobile), abertura da tela do visualizador, ajustes no leitor (inclusive posição do menu de contexto, slider de rolagem do mouse, desfoque global/local, seleção avançada e alças de seleção no desktop, lado da barra de pintura e seções desktop ocultas no celular), botão `viewer-settings` da AppBar e aplicação do tema no `MaterialApp` |
| `test/features/settings/app_information_test.dart` | Template do **Sobre** com substituição de variáveis, seção no mobile e fallback de versão |
| `test/features/viewer/pdf_selection_controller_test.dart` | Seleção rápida, alças fora do toque (detecção de toque, estado do arraste), menu de contexto (posição fixa, seguindo o PDF, caixa mobile com ícones e três pontinhos, posicionamento acima/abaixo/centro e desfoque), temas e atalhos |
| `test/features/viewer/pdf_selection_handles_test.dart` | Sobreposição das alças: posicionamento LTR/RTL, formatos, conversão global→documento e início/atualização/fim do arraste |
| `test/features/viewer/overlay_appearance_test.dart` | `OverlayBlur` condicional, recorte arredondado/retangular e aplicação do desfoque na barra, no painel de desempenho e no painel de anotações |
| `test/features/viewer/pdf_viewer_params_test.dart` | `scrollByMouseWheel`, delegate de física suave e `buildSelectionHandle` conforme o `PdfSelectionBehavior` |
| `test/features/viewer/selection_behavior_test.dart` | Resolução do `PdfSelectionBehavior` no desktop (padrão/avançado) e no mobile (avançado forçado) |

> **Pendente:** a transparência dos componentes ainda não tem testes. Cobertura
> sugerida: padrões e regra global/local em `app_settings_test.dart`
> (`transparencyOf`, JSON com valores inválidos, igualdade com mapa vazio),
> setters e arredondamento em `settings_controller_test.dart`, e os sliders (modo
> global × local) em `settings_page_test.dart`.

## Painel de desempenho

O modo de depuração é uma preferência persistida (`debugEnabled`, `false` por
padrão) com intervalo configurável (`debugRefreshIntervalMs`, opções 500, 1000,
2000 e 5000 ms) e flags por métrica (`debugShowFps`, `debugShowPageLoad`,
`debugShowMemory`, `debugShowStorage`).

- `DetiumApp` espelha essas preferências em um
  `ValueNotifier<PerformanceMetricsConfig>` e o injeta no `PdfViewerPage`.
- `PdfViewerPage` cria um `PerformanceMonitor` somente quando o modo está ativo
  e o descarta/reconstitui quando a configuração muda; o painel
  `PerformancePanel` é um card arrastável posicionado no corpo (abaixo da
  AppBar), limitado pelas bordas da área e pelo painel lateral de anotações
  quando aberto; fora do card os eventos seguem para o PDF.
- `PerformanceMonitor` mede FPS via `SchedulerBinding` timings, tempo de
  carregamento de página pela transição de `PdfViewerController.visibleRenderState`,
  memória residente via `ProcessInfo.currentRss` e tamanho do PDF via
  `File(path).length()`, atualizando a cada intervalo configurado.
- Cada métrica é uma subclasse selada de `PerformanceMetric` (`FpsMetric`,
  `PageLoadMetric`, `MemoryMetric`, `StorageMetric`) com sua flag `enabled`.

| Componente | Arquivo |
|---|---|
| Métricas e configuração | [`lib/features/viewer/domain/performance/performance_metric.dart`](../../lib/features/viewer/domain/performance/performance_metric.dart) |
| Coletor periódico | [`lib/features/viewer/presentation/performance/performance_monitor.dart`](../../lib/features/viewer/presentation/performance/performance_monitor.dart) |
| Painel flutuante | [`lib/features/viewer/presentation/performance/performance_panel.dart`](../../lib/features/viewer/presentation/performance/performance_panel.dart) |
| Testes | `test/features/viewer/performance_metric_test.dart`, `test/features/viewer/performance_panel_test.dart` |
