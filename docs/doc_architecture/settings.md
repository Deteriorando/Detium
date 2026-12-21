[← Voltar ao índice](../README.md)

# Configurações — implementação

> **Status:** ✅ implementado no desktop Linux; mobile em validação.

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
- `TransparentComponent { floatingToolbar, performancePanel, selectionMenu,
  annotationsPanel }` — componentes flutuantes com transparência ajustável;
  cada um guarda o rótulo e a transparência local padrão
  (`defaultTransparency`: 0.45, 0.05, 0.0 e 0.0).
- `AppSettings` — objeto imutável com `copyWith`, `toJson`, `fromJson`,
  igualdade e hash. Campos desconhecidos ou inválidos caem nos padrões.
  Para a transparência guarda `transparencyUseGlobal` (padrão `true`),
  `globalTransparency` (padrão 0.2) e `componentTransparency` (mapa com os
  valores locais já escolhidos). Três métodos resolvem o valor efetivo:
  `localTransparency(c)`, `transparencyOf(c)` (global ou local conforme o modo)
  e `opacityOf(c)` (`1 - transparencyOf(c)`).

`SettingsController` estende `ChangeNotifier`:

- `load()` carrega uma única vez e preserva o estado padrão em caso de erro.
- Cada `set...` atualiza o estado, notifica a interface e enfileira a gravação
  (`_writes`) para evitar escritas simultâneas.
- `setTransparencyUseGlobal`, `setGlobalTransparency` e
  `setComponentTransparency` alteram a transparência; os dois últimos recusam
  valores fora de 0.0–0.9 e arredondam para o passo de 5%.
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
    "viewerStartWithSelection": true,
    "viewerOpenAnnotationsOnStart": false,
    "viewerHighlightColor": "yellow",
    "viewerMouseScrollAmount": 0.4,
    "viewerContextMenuPosition": "fixedOnScreen",
    "transparencyUseGlobal": false,
    "globalTransparency": 0.2,
    "componentTransparency": {
      "floatingToolbar": 0.45,
      "annotationsPanel": 0.1
    }
  }
}
```

A leitura aceita o objeto aninhado em `settings` ou o formato plano e ignora
arquivos vazios/corrompidos. A gravação é atômica
(`core/storage/atomic_file.dart`: arquivo `.tmp` + `rename`), preservando o JSON
anterior se a escrita falhar. `createSettingsRepository()` é a fábrica usada em
produção.

## Apresentação

São duas telas independentes:

- `SettingsPage` — título **Configurações**, corpo `AppSettingsView`:
  `SegmentedButton` de tema, `ChoiceChip`s de cor de destaque, atalho
  **Configurações do visualizador** e botão **Restaurar padrões**. O atalho
  empurra `ViewerSettingsPage` com o mesmo controlador.
- `ViewerSettingsPage` — título **Configurações do visualizador**, corpo
  `ViewerSettingsView`: `SwitchListTile`s de abertura,
  `SegmentedButton` de `viewerContextMenuPosition` (**Segue o PDF** / **Fixo
  na tela**), `Slider` de `viewerMouseScrollAmount` (0.1 a 1.0, passo 0.1,
  padrão 0.4), `ChoiceChip`s de cor do marca-texto, a seção **Transparência
  dos componentes** (switch `transparency-use-global` e sliders
  `transparency-global` ou `transparency-<componente>`) e a seção de recursos
  futuros.

Cada tela envolve o conteúdo em um `ListenableBuilder` para refletir as
mudanças do controlador. A Home expõe o botão `open-settings` na AppBar, e o
`ViewerAppBar` expõe o botão `viewer-settings`; os dois callbacks são ligados no
`app/` para empurrar a rota correspondente com o mesmo controlador.

## Integração com o app

`DetiumApp` cria (ou recebe por injeção) o `SettingsController` e:

- envolve o `MaterialApp` em `ListenableBuilder`, aplicando
  `ColorScheme.fromSeed` claro/escuro e `themeMode`;
- passa `viewerStartWithSelection` e `viewerOpenAnnotationsOnStart` ao
  `PdfViewerPage`, além de `onOpenViewerSettings` para abrir a tela separada
  pelo botão do leitor;
- espelha `viewerMouseScrollAmount` em um `ValueNotifier<double>` injetado no
  `PdfViewerPage`; o `PdfRenderView` escuta esse notifier e atualiza
  `PdfViewerParams.scrollByMouseWheel` sem recarregar o documento;
- espelha `viewerContextMenuPosition` em um `ValueNotifier<bool>` injetado no
  `PdfViewerPage`/`PdfRenderView`; o menu de contexto acompanha o PDF quando
  ativo ou congela a âncora na tela por sessão, sem recarregar o documento;
- espelha a transparência efetiva em um `ValueNotifier<ViewerOverlayOpacity>`
  injetado no `PdfViewerPage` (barra, painel de desempenho e menu de seleção) e
  repassa `opacityOf(annotationsPanel)` ao `AnnotationsPanel` dentro de um
  `ListenableBuilder` no builder do painel;
- converte `ViewerHighlightColor` para `MarkingColor` ao criar marcações livres
  e vinculadas.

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
`app/` converte as preferências em `ViewerOverlayOpacity` (três `double`s de
opacidade) e as entrega por `ValueListenable`, no mesmo padrão de
`mouseScrollAmount` e `contextMenuFollowsPdf`:

| Componente | Como recebe a opacidade | Aplicação |
|---|---|---|
| `FloatingToolbar` | `ToolbarOverlay(opacity:)` dentro de um `ValueListenableBuilder` na `PdfViewerPage` | `Colors.black.withValues(alpha: opacity)` no fundo da pílula |
| `PerformancePanel` | `opacity:` dentro de um `ValueListenableBuilder` na `PdfViewerPage` | `colorScheme.surface.withValues(alpha: opacity)` no card |
| Menu de seleção | `PdfRenderView.overlayOpacity` lido em `_buildContextMenu` → `buildPdfSelectionContextMenu(opacity:)` | `surfaceContainerHigh.withValues(alpha: opacity)` no `Material` |
| `AnnotationsPanel` | `opacity:` passado pelo `_buildAnnotationsPanel` do `app/` | `colorScheme.surface.withValues(alpha: opacity)` no `Material` |

O menu de seleção lê o valor no momento em que é construído, então a mudança só
aparece no próximo menu aberto. Sem `overlayOpacity` injetado (por exemplo em
testes de widget), o leitor usa `ViewerOverlayOpacity()` com a aparência
original: 0.55 na barra, 0.95 no painel de desempenho e 1.0 no menu.

### Limitações

- Só a barra tem desfoque de fundo (`BackdropFilter`); nos demais componentes,
  transparência alta reduz a legibilidade sobre texto do PDF.
- O painel de desempenho tinha opacidade fixa de 0.94; o padrão local passou a
  ser 5% de transparência (0.95), por causa do passo de 5% do slider.

## Testes

| Arquivo | Cobertura |
|---|---|
| `test/app_settings_test.dart` | Padrões, `copyWith`, JSON completo, tolerância a campos inválidos e rótulos |
| `test/settings_controller_test.dart` | Carga, alterações com notificação/persistência, no-op sem mudança e restauração dos padrões |
| `test/json_settings_repository_test.dart` | Caminho do arquivo, formato, persistência entre instâncias, arquivo vazio/corrompido e formato plano |
| `test/settings_page_test.dart` | Tela geral (tema, cor, restaurar, depuração), abertura da tela do visualizador, ajustes no leitor (inclusive posição do menu de contexto e slider de rolagem do mouse), botão `viewer-settings` da AppBar e aplicação do tema no `MaterialApp` |
| `test/pdf_selection_controller_test.dart` | Seleção rápida, menu de contexto (posição fixa e seguindo o PDF), temas e atalhos |
| `test/pdf_viewer_params_test.dart` | `scrollByMouseWheel` e delegate de física suave no `PdfViewerParams` |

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
| Testes | `test/performance_metric_test.dart`, `test/performance_panel_test.dart` |
