[← Voltar ao índice](../README.md)

# Módulo de Configurações

> **Status:** ✅ implementado no desktop (Linux/Windows) e mobile (Android), incluindo as abas **Geral** e **Sobre**.

O Detium tem **duas telas de configuração separadas**:

1. **Configurações** (gerais do app) — aberta pelo ícone de engrenagem na
   AppBar da Home.
2. **Configurações do visualizador** — aberta pelo botão de engrenagem na
   AppBar do próprio leitor ou pelo atalho **Configurações do visualizador** na
   tela geral.

Todas as alterações são aplicadas na hora e persistidas no mesmo arquivo:
`<suporte do app>/settings/settings.json`.

## Tela Configurações (app)

A tela tem duas abas: **Geral** (preferências abaixo) e **Sobre** (informações
do aplicativo).

### Aba Geral

Preferências gerais do aplicativo:

- **Aparência → Tema:** `Sistema`, `Claro` ou `Escuro`, usando o `ThemeMode` do
  Material. O modo `Sistema` acompanha a configuração do sistema operacional.
- **Aparência → Cor de destaque:** azul, verde, roxo, laranja, verde-água,
  vermelho, cinza ou ciano. A
  cor é usada como semente do `ColorScheme` do Material e tinge botões, chips,
  AppBars e demais componentes.
- **Aparência → Arredondamento dos cartões de PDF:** slider de 0 a 24 px (padrão
  12 px, passo de 1 px) que controla o raio dos cantos dos cartões quadrados da
  Home (Minha biblioteca, PDFs encontrados e Favoritos). O formato quadrado é
  mantido em qualquer valor.
- **Busca automática de PDFs:** switch disponível no Android, Linux e Windows
  (`autoPdfSearchEnabled`, desligado por padrão). No Android pede permissão de
  acesso aos arquivos antes de ligar e mostra orientação/botões quando a
  permissão é negada ou revogada; no desktop pesquisa as pastas cadastradas.
  A seção aparece quando `supportsPdfDiscovery` é verdadeiro ou há um
  `PdfSearchCoordinator` no escopo.
- **Diretórios de pesquisa (somente desktop):** cadastro manual do caminho ou
  seleção pelo seletor de pastas (`file_picker`), ativação de **Incluir
  subpastas** e remoção. A ordem cadastrada é a prioridade da busca e a lista
  fica persistida em `discoveryDirectories`; a seção aparece quando
  `supportsPdfDiscovery` é verdadeiro e não estamos no mobile (Linux/Windows),
  ficando oculta no Android e no iOS/macOS.
- **Visualizador:** atalho que abre a tela separada de configurações do leitor.
- **Atualizações:** exibida quando há um `UpdateController` (Android, Linux e
  Windows; não iOS). Mostra a versão atual e o botão **Verificar atualizações**,
  com mensagem de resultado/erro na verificação manual.
- **Depuração:** modo de depuração, intervalo de atualização e métricas exibidas
  no painel de desempenho do leitor.
- **Restaurar padrões:** devolve todas as preferências (inclusive as do
  visualizador) ao padrão de fábrica.

### Aba Sobre

Disponível no desktop e no mobile, separada das preferências visuais:
exibe a versão instalada (lida do `UpdateController` quando disponível e, como
alternativa, via `PackageInfo`), o criador do app e um texto informativo
editável já preenchido com links, contatos e informação de doação via Pix. O
texto fica em `lib/features/settings/domain/app_information.dart` como template
e aceita as variáveis `{{app}}`, `{{version}}`, `{{creator}}` e
`{{platform}}`.

## Tela Configurações do visualizador

Ponto de entrada para as customizações do leitor de PDF. As opções já
funcionais são:

- **Iniciar com seleção de texto:** abre cada documento com a ferramenta de
  seleção ativa, em vez de mover a página.
- **Abrir painel de anotações:** mostra o painel lateral (ou a folha inferior, no
  celular) de anotações assim que o PDF carrega.
- **Seleção avançada (somente desktop):** switch desligado por padrão. Quando
  ligado, o computador usa o mesmo comportamento de seleção do celular: menu
  de contexto compacto com ícones e alças de seleção personalizáveis. Desligado,
  o visualizador mantém o menu amplo e o desenho nativo das alças do pdfrx. No
  celular a seleção avançada é sempre obrigatória e o switch não é exibido.
- **Menu de contexto (desktop com seleção avançada desligada):** escolha entre
  **Segue o PDF** (o menu acompanha o trecho selecionado ao rolar ou mover o
  documento e pode sair da área visível junto com ele, sem ficar preso nas
  bordas ou na toolbar) e **Fixo na tela** (o menu permanece no mesmo ponto da
  tela, ignorando arrastos, e só fecha com clique fora, ação escolhida ou
  `Esc`). O padrão é **Fixo na tela**; a alteração vale na hora para o leitor
  aberto e fica persistida. Com a **Seleção avançada** ligada a seção é
  ocultada, pois o menu compacto é posicionado automaticamente ao redor da
  seleção.
- **Rolagem com o mouse:** a roda do mouse no leitor usa animação física suave;
  o slider **Distância por rolagem** ajusta de 10% a 100% (padrão 40%) o quanto a
  página avança a cada evento da roda. A velocidade efetiva usa escala de 3×
  sobre o padrão do pdfrx, então o padrão de 40% é cerca de 6 vezes mais rápido
  que o padrão do pdfrx e 100% chega a 15×. A alteração vale na hora para o
  leitor aberto e fica persistida.
- **Cor do marca-texto:** amarelo, verde, azul, rosa, vermelho, cinza ou ciano. É
  a cor padrão das novas
  marcações livres e das criadas junto com anotações.
- **Escolher cor antes de marcar:** desligada, todas as marcações livres usam a
  cor padrão atual, inclusive as antigas. Ligada, o app pede a cor a cada nova
  marcação e cada uma mantém a própria. Remover uma marcação não pede cor.
- **Barra de pintura (somente mobile):** escolha entre **Esquerda** (padrão) e
  **Direita** em qual lado da tela a barra vertical de desenho fica
  centralizada verticalmente. A seção aparece apenas quando `isMobilePlatform`
  é verdadeiro e a alteração vale na hora para o leitor aberto.
- **Alças de seleção de texto:** escolha entre **Circular** (padrão),
  **Triangular** e **Quadrada** para os indicadores de ajuste da seleção de
  texto no visualizador. No celular a seção aparece sempre (seleção avançada
  obrigatória); no desktop ela aparece quando a **Seleção avançada** está
  ligada. Desligada no desktop, o visualizador mantém o desenho padrão do
  pdfrx. A alteração vale na hora para o leitor aberto e fica persistida.
- **Transparência dos componentes:** controla o quanto o fundo das camadas
  flutuantes deixa o PDF aparecer por trás. Veja a seção
  [Transparência dos componentes](#transparência-dos-componentes) abaixo.
- **Desfoque dos componentes:** aplica um desfoque de fundo (blur) às camadas
  flutuantes, de 0 a 32 px, de forma global (mesmo valor para todas) ou ajustada
  componente a componente. Veja a seção
  [Desfoque dos componentes](#desfoque-dos-componentes) abaixo.

A seção **Personalização avançada** lista os recursos planejados para esta tela
— modo escuro verdadeiro no PDF, layout/navegação, lupa/réguas e atalhos
personalizados — e indica que ainda não estão disponíveis.

## Transparência dos componentes

A seção **Transparência dos componentes** da tela do visualizador tem dois
modos, escolhidos pelo switch **Usar transparência global**:

- **Global (padrão, ligado):** um único slider, **Todos os componentes**, define
  a transparência de todas as camadas flutuantes ao mesmo tempo. O padrão é 20%.
- **Local (switch desligado):** o slider global some e aparece um slider para
  cada componente, cada um com a própria transparência.

| Componente | Padrão no modo local | Observação |
|---|---|---|
| Barra de ferramentas | 45% | Já tem desfoque de fundo (vidro fosco), então continua legível com valores altos |
| Painel de desempenho | 5% | Card arrastável do modo de depuração |
| Menu de seleção | 0% (opaco) | O valor é lido ao abrir o menu; mudanças valem no próximo menu |
| Painel de anotações | 0% (opaco) | Painel lateral direito |

Regras que valem nos dois modos:

- Os sliders vão de **0% a 90%**, em passos de 5%. O teto de 90% evita
  componentes totalmente invisíveis e impossíveis de usar.
- A transparência afeta **somente o fundo** do componente; textos, ícones e
  bordas continuam opacos.
- Os valores locais ficam guardados mesmo com o modo global ligado: ao voltar
  para o modo local, cada componente retoma o último valor escolhido. Enquanto o
  modo global está ligado, os valores locais não têm efeito.
- A alteração vale na hora para o leitor aberto e fica persistida.
- **Restaurar padrões** volta ao modo global em 20% e apaga os ajustes locais.

> **Atenção:** combine transparência alta com o desfoque dos componentes para
> manter a legibilidade sobre texto do PDF. Sem desfoque, o painel de
> desempenho, o menu de seleção e o painel de anotações podem ficar difíceis de
> ler com transparência alta.

## Desfoque dos componentes

A seção **Desfoque dos componentes** fica logo abaixo da transparência na tela
**Configurações do visualizador** e tem dois modos, escolhidos pelo switch
**Usar desfoque global**:

- **Global (switch ligado):** um único slider, **Todos os componentes**, define
  o desfoque de todas as camadas flutuantes ao mesmo tempo. O padrão do slider
  é 16 px.
- **Local (padrão, switch desligado):** o slider global some e aparece um slider
  para cada componente, cada um com o próprio desfoque.

| Componente | Padrão no modo local | Observação |
|---|---|---|
| Barra de ferramentas | 16 px | Mantém o efeito de vidro fosco original |
| Painel de desempenho | 0 px | Card arrastável do modo de depuração |
| Menu de seleção | 0 px | O valor é lido ao abrir o menu; mudanças valem no próximo menu |
| Painel de anotações | 0 px | Painel lateral direito |

Regras que valem nos dois modos:

- Os sliders vão de **0 a 32 px**, em passos de 1 px; 0 px desliga o desfoque.
- O desfoque é aplicado **somente no fundo** (`BackdropFilter`), suavizando o
  PDF e o conteúdo atrás do componente; textos, ícones e bordas continuam
  nítidos.
- Os valores locais ficam guardados mesmo com o modo global ligado: ao voltar
  para o modo local, cada componente retoma o último valor escolhido. Enquanto o
  modo global está ligado, os valores locais não têm efeito.
- O desfoque é independente da transparência (global ou local).
- A alteração vale na hora para o leitor aberto e fica persistida.
- **Restaurar padrões** volta ao modo local (desfoque global desligado), 16 px
  na barra, 0 px nos demais componentes e apaga os ajustes locais.

## Persistência e integração

- **Arquivo:** `<suporte do app>/settings/settings.json`, com `version` e o
  objeto `settings`. No Linux, fica em `~/.local/share/<app>/settings/`.
- **Tolerância:** campos ausentes ou inválidos caem nos padrões (`light`,
  `blue`, arredondamento dos cartões `12` px, lista vazia de diretórios de
  pesquisa, `viewerAdvancedSelection` desligado no desktop, alça de seleção
  `circular`, marca-texto `yellow`, menu de contexto `fixedOnScreen`,
  transparência global ligada em 20%, desfoque global desligado e desfoque
  padrão por componente, switches desligados). A chave legada
  `mobileSelectionHandleShape` ainda é lida quando `selectionHandleShape` não
  existe, migrando o valor salvo das versões anteriores. Valores de
  arredondamento fora de 0–24 px caem no padrão na leitura e são recusados pelo
  controller; valores de transparência fora de 0%–90%, valores de desfoque
  (global ou local) fora de 0–32 px e componentes desconhecidos em
  `componentTransparency`/`componentBlur` são ignorados. Diretórios de pesquisa
  com caminho vazio/inválido são descartados e duplicados são removidos
  preservando a ordem.
- **Tema:** `DetiumApp` escuta o `SettingsController` e reconstrói o
  `MaterialApp` com `theme`, `darkTheme` e `themeMode` derivados das
  preferências.
- **Home:** `pdfCardCornerRadius` é lido pelos cartões quadrados das seções da
  Home; `discoveryDirectories` alimenta a busca manual no desktop e o
  `PdfSearchCoordinator` (exposto por `PdfSearchScope`) coordena a busca
  automática e a permissão no Android; os diretórios em si são administrados
  em **Configurações → Geral → Diretórios de pesquisa**.
- **Atualizações:** `DetiumApp` cria o `UpdateController` (quando a plataforma
  suporta), envolve a árvore em `UpdateScope` e delega ao
  `UpdatePromptCoordinator` a exibição do `UpdateDialog` quando surge uma nova
  revisão disponível. A aba **Geral** mostra a versão e o botão de verificação
  manual; a aba **Sobre** usa a mesma versão como fallback.
- **Sincronização:** `ViewerSettingsBindings` centraliza os `ValueNotifier`s
  derivados das preferências (desempenho, rolagem, menu de contexto, escolha de
  cor antes de marcar, aparência das camadas, comportamento de seleção e lado
  da barra de pintura), enquanto o tema é resolvido por `app_theme.dart`.
- **Visualizador:** as opções de abertura são passadas ao `PdfViewerPage`, o
  botão `viewer-settings` da AppBar do leitor abre a tela separada, a cor do
  marca-texto é convertida para `MarkingColor` no `app/` e o posicionamento do
  menu de contexto é espelhado em um `ValueNotifier<bool>` injetado no leitor
  (atualizado na hora sem recarregar o PDF). O `app/` resolve o
  `PdfSelectionBehavior` a partir de `viewerAdvancedSelection`,
  `selectionHandleShape` e da plataforma (`isMobilePlatform` força a seleção
  avançada ativa), espelhando-o em um `ValueNotifier<PdfSelectionBehavior>`
  injetado no leitor. Com a seleção avançada ativa, o visualizador usa o menu
  compacto e converte o formato para `PdfSelectionHandleShape`; desligada no
  desktop, mantém o menu amplo e `buildSelectionHandle` nulo. A aparência
  efetiva (opacidade e desfoque) da barra, do painel de desempenho e do menu de
  seleção é calculada no `app/` e espelhada em um
  `ValueNotifier<ViewerOverlayAppearance>`; a opacidade e o desfoque do painel
  de anotações são aplicados direto no builder que o app injeta no leitor.
- **Injeção em testes:** `DetiumApp(settings: ...)` aceita um
  `SettingsController` alternativo.

## Modo de depuração e painel de desempenho

A seção **Depuração** da tela geral fica desligada por padrão:

- **Modo de depuração:** quando ativo, o visualizador exibe um card flutuante
  logo abaixo da AppBar, sempre aberto enquanto a opção estiver ligada. O card
  pode ser arrastado pela tela, ficando limitado pela AppBar, pelas bordas e
  pelo painel de anotações quando ele está aberto; fora do card os cliques
  continuam chegando ao PDF.
- **Atualizar a cada:** intervalo de coleta das métricas — 0,5 s, 1 s (padrão),
  2 s ou 5 s.
- **Métricas exibidas:** cada informação pode ser ligada/desligada
  individualmente — **FPS**, **Carregamento de páginas** (ms), **Memória RAM** e
  **Armazenamento do livro** (tamanho do PDF aberto).

O painel usa os valores persistidos em `settings.json` (`debugEnabled`,
`debugRefreshIntervalMs`, `debugShowFps`, `debugShowPageLoad`,
`debugShowMemory`, `debugShowStorage`) e se atualiza no intervalo escolhido.

### Componentes e arquivos

| Componente | Arquivo | Responsabilidade |
|---|---|---|
| Modelo de preferências | [`lib/features/settings/domain/app_settings.dart`](../../lib/features/settings/domain/app_settings.dart) | `AppSettings`, enums de tema, cor de destaque, cor do marca-texto, escolha de cor antes de marcar, busca automática de PDFs, posição do menu de contexto, seleção avançada, formato das alças de seleção, lado da barra de pintura mobile, depuração e `TransparentComponent`, com JSON tolerante, as regras global/local de transparência e de desfoque |
| Controlador | [`lib/features/settings/domain/settings_controller.dart`](../../lib/features/settings/domain/settings_controller.dart) | Estado observável, alterações imediatas e gravações encadeadas |
| Repositório | [`lib/features/settings/data/json_settings_repository.dart`](../../lib/features/settings/data/json_settings_repository.dart) | Leitura/gravação de `settings.json` |
| Tela geral | [`lib/features/settings/presentation/settings_page.dart`](../../lib/features/settings/presentation/settings_page.dart) | AppBar **Configurações** com as abas **Geral** e **Sobre** |
| Tela do visualizador | [`lib/features/settings/presentation/viewer_settings_page.dart`](../../lib/features/settings/presentation/viewer_settings_page.dart) | AppBar **Configurações do visualizador** e conteúdo do leitor |
| Conteúdo do app | [`lib/features/settings/presentation/widgets/app_settings_view.dart`](../../lib/features/settings/presentation/widgets/app_settings_view.dart) | Conteúdo da aba **Geral**: aparência, busca automática de PDFs, diretórios de pesquisa, atalho para o visualizador, atualizações, depuração e restauração dos padrões |
| Busca automática de PDFs | [`lib/features/discovery/presentation/pdf_search_settings.dart`](../../lib/features/discovery/presentation/pdf_search_settings.dart) | Switch de busca automática, confirmação/permissão no Android e avisos de permissão ou diretório ausente |
| Diretórios de pesquisa | [`lib/features/settings/presentation/widgets/general_settings/discovery_settings.dart`](../../lib/features/settings/presentation/widgets/general_settings/discovery_settings.dart) | Cadastro, seletor de pasta, recursividade e remoção de diretórios (desktop) |
| Conteúdo da aba Sobre | [`lib/features/settings/presentation/widgets/general_settings/app_information_settings.dart`](../../lib/features/settings/presentation/widgets/general_settings/app_information_settings.dart) | Versão instalada, criador e texto-template preenchido do app na aba **Sobre** |
| Informações do app | [`lib/features/settings/domain/app_information.dart`](../../lib/features/settings/domain/app_information.dart) | Template e variáveis `{{app}}`, `{{version}}`, `{{creator}}` e `{{platform}}` |
| Bindings do visualizador | [`lib/app/controllers/viewer_settings_bindings.dart`](../../lib/app/controllers/viewer_settings_bindings.dart) | Projeta `AppSettings` nos notificadores usados pelo leitor e sincroniza alterações |
| Tema do app | [`lib/app/app_theme.dart`](../../lib/app/app_theme.dart) | `buildAppTheme` e `appThemeMode` a partir das preferências |
| Diálogo de atualização | [`lib/app/controllers/update_prompt_coordinator.dart`](../../lib/app/controllers/update_prompt_coordinator.dart) | Apresenta o `UpdateDialog` quando uma nova revisão fica disponível |
| Conteúdo do visualizador | [`lib/features/settings/presentation/widgets/viewer_settings_view.dart`](../../lib/features/settings/presentation/widgets/viewer_settings_view.dart) | Opções de abertura, seleção avançada (desktop), posição do menu de contexto, slider de rolagem do mouse, cor do marca-texto, lado da barra de pintura mobile, alças de seleção de texto, sliders de transparência (global e por componente), sliders de desfoque (global e por componente) e lista de recursos futuros |
| Barra de pintura mobile | [`lib/features/settings/presentation/widgets/viewer_settings/drawing_bar_settings.dart`](../../lib/features/settings/presentation/widgets/viewer_settings/drawing_bar_settings.dart) | Seletor Esquerda/Direita exibido somente no mobile |
| Seleção avançada (desktop) | [`lib/features/settings/presentation/widgets/viewer_settings/advanced_selection_settings.dart`](../../lib/features/settings/presentation/widgets/viewer_settings/advanced_selection_settings.dart) | Switch **Seleção avançada** exibido somente no desktop |
| Alças de seleção de texto | [`lib/features/settings/presentation/widgets/viewer_settings/selection_handle_settings.dart`](../../lib/features/settings/presentation/widgets/viewer_settings/selection_handle_settings.dart) | Seletor Circular/Triangular/Quadrada exibido sempre no mobile e no desktop quando a seleção avançada está ligada |
| Aparência das camadas | [`lib/features/viewer/domain/overlay_appearance.dart`](../../lib/features/viewer/domain/overlay_appearance.dart) | `ViewerOverlayAppearance`: opacidade e desfoque de barra, painel de desempenho e menu de seleção entregues ao leitor sem acoplá-lo às configurações |
| Controlador de páginas | [`lib/app/controllers/app_pages_controller.dart`](../../lib/app/controllers/app_pages_controller.dart) | `AppPagesController`: mantém o `Navigator`, abre configurações e só entra no leitor após PDF validado |
| Orquestração de anotações/marcações | [`lib/app/controllers/annotations_markings_orchestrator.dart`](../../lib/app/controllers/annotations_markings_orchestrator.dart) | `AnnotationsMarkingsOrchestrator`: diálogo, marcação vinculada, alternância livre, remoção em cascata e painel |
| Registro do histórico | [`lib/app/controllers/reading_history_recorder.dart`](../../lib/app/controllers/reading_history_recorder.dart) | `ReadingHistoryRecorder`: abertura e progresso do leitor no `ReadingHistory` |
| Desfoque das camadas | [`lib/features/viewer/presentation/widgets/overlay_blur.dart`](../../lib/features/viewer/presentation/widgets/overlay_blur.dart) | `OverlayBlur`: aplica `BackdropFilter` com o sigma configurado e sempre recorta o filtro pela forma (`ClipRRect` no arredondamento ou `ClipRect`) |

## Sobre e doações

A aba **Sobre**, separada das preferências visuais, já faz parte das
configurações gerais no desktop e no mobile, com versão instalada, criador e o
texto-modelo com variáveis definido em
[`app_information.dart`](../../lib/features/settings/domain/app_information.dart).

O texto da aba **Sobre** já inclui contatos do desenvolvedor e a informação de
doação via Pix. A documentação de produto original também previa cards
dedicados de **Doações** com links e QR Code Pix no desktop; esses cards
separados ainda não fazem parte das telas implementadas.
