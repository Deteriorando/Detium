[← Voltar ao índice](../README.md)

# Módulo de Visualização do PDF e Ferramentas (Viewer Feature)

> **Status:** ✅ funcional (versão 1.0). A Home lista biblioteca, PDFs encontrados (manual no desktop e busca automática no Android/Linux/Windows), favoritos e recentes; o visualizador abre PDFs, retoma a última página pelo histórico, navega páginas, aplica zoom, alterna entre mover, selecionar texto e desenhar (lápis/borracha), salva anotações em um painel lateral direito, destaca trechos com marca-texto livre ou vinculado às anotações e lista as marcações do documento.
> O restante desta página separa o que **já existe** do que é **visão de produto**.

## ✅ Estado atual (implementado)

| Recurso | Comportamento |
|---|---|
| Abertura | Botão "Abrir PDF" na [Home](ux_home.md) valida o arquivo antes de empurrar o viewer |
| Abrir outro PDF | Apenas nos estados vazio/erro do `PdfRenderView`; bloqueia o app durante a seleção e só troca o documento após validar. A AppBar do leitor tem os botões de marcações e de anotações |
| Preferências de abertura | A tela **Configurações do visualizador**, aberta pelo botão de engrenagem na AppBar do leitor (ou pelo atalho nas configurações gerais), define a ferramenta inicial (mover/selecionar), se o painel de anotações abre junto, se a **Seleção avançada** está ativa no desktop (desligada por padrão; sempre ativa no mobile), o formato das alças de seleção, se o menu de contexto segue o PDF ou fica fixo na tela (desktop com seleção avançada desligada), a cor padrão do marca-texto, a distância de rolagem da roda do mouse (10%–100%, padrão 40%, com escala de 3× sobre o padrão do pdfrx), a transparência do fundo da barra flutuante, do painel de desempenho, do menu de contexto e do painel de anotações (global ou por componente, 0%–90%) e o desfoque de fundo desses componentes (global ou por componente, 0–32 px; veja [Configurações](ux_settings.md#desfoque-dos-componentes)) |
| Retomar leitura | Item do histórico é validado na Home e abre o arquivo direto na última página lida |
| Fechar PDF | Sair do leitor pela seta de voltar do `Scaffold`; o `dispose` descarrega o progresso e libera documento/cache |
| Renderização | `PdfViewer` do pdfrx (arquivo local no desktop/mobile) |
| Barra flutuante | Pílula com blur (`BackdropFilter`) configurável e fundo com transparência configurável, aparece somente com documento aberto; o botão de desenho ativa/desativa a ferramenta **Desenhar** e a barra de pintura aparece somente enquanto ela está selecionada, sumindo ao trocar para **Mover**, **Selecionar texto** ou ao desligar o desenho; no mobile, a barra de pintura é vertical, com rolagem interna e centralizada verticalmente no lado esquerdo (padrão) ou direito; alternar entre lápis e borracha mantém o mesmo tamanho da barra |
| Ferramenta mover (pan) | Desativa a seleção de texto; a navegação usa scroll/arrasto do viewer, com roda do mouse animada por física suave e distância configurável |
| Ferramenta seleção | `textSelectionParams.enabled: true`; arrastar seleciona texto (inclusive entre páginas), duplo clique seleciona a palavra, triplo clique seleciona a linha, quatro cliques selecionam o parágrafo e o clique simples limpa a seleção já no `pointer up` (sem esperar o timeout de duplo clique do `GestureDetector`); cliques no menu de contexto, arrastos, cancelamentos e long press preservam a seleção. O comportamento visual e o menu seguem o `PdfSelectionBehavior` resolvido pelo app: **Seleção avançada** ativa no mobile (obrigatória) e opcional no desktop |
| Desenho (lápis/borracha) | O botão **Desenhar** da barra flutuante ativa a ferramenta de desenho; a barra de pintura aparece somente enquanto ela está selecionada e some ao voltar para **Mover**/**Selecionar texto** ou desligar o desenho. A barra permite escolher lápis ou borracha, cor, espessura do lápis, raio da borracha e desfazer; os traços são persistidos em `<suporte>/drawings/drawings.json` e repintados sobre o PDF em qualquer zoom |
| Seleção por linha/parágrafo | Triplo/quádruplo clique convertem o ponto clicado para coordenadas da página, carregam o texto estruturado do `pdfrx` (`PdfPageTextCache`) e aplicam `setTextSelectionPointRange`; a linha visual vai até a quebra `\n` e o parágrafo é delimitado por linha vazia, espaçamento vertical maior, mudança de alinhamento/indentação ou linha anterior curta. No caso de parágrafos longos em várias linhas, a linha só é considerada curta quando sobra mais que `max(3 × altura da linha, 20% da largura da coluna)`, evitando cortar o parágrafo por pequenas variações de largura; o intervalo sempre abrange o parágrafo inteiro, mesmo iniciado no meio, e respeita pontuação/espaços internos e limites entre blocos |
| Alças de seleção (seleção avançada) | O formato das alças é configurável em **Configurações do visualizador → Alças de seleção de texto** (Circular padrão, Triangular ou Quadrada) e é compartilhado entre toque e mouse/caneta. No celular a configuração aparece sempre (seleção avançada obrigatória); no desktop aparece junto da **Seleção avançada** e só é aplicada quando ela está ligada. Em toque o pdfrx chama `PdfTextSelectionParams.buildSelectionHandle`; fora do toque (mouse, caneta ou seleção por teclado), como o pdfrx não desenha alças para esses ponteiros, a sobreposição `PdfSelectionHandleOverlay` usa o mesmo desenho e permite arrastar cada alça com `setTextSelectionPointRange`, inclusive atravessando a outra ponta. Desligada no desktop, `buildSelectionHandle` permanece nulo (desenho padrão do pdfrx) e não há sobreposição de alças |
| Copiar texto | Menu de contexto (botão direito) e `Ctrl/Cmd+C` copiam a seleção mantendo-a ativa, com aviso "Texto copiado." em card flutuante com fade; `Ctrl/Cmd+A` seleciona tudo e `Esc` limpa; PDFs sem permissão de cópia mostram "Este PDF não permite copiar texto." |
| Menu de contexto | Itens próprios em português ("Marcar", "Anotar", "Copiar" e "Selecionar tudo") via `buildContextMenu`. No **desktop com a Seleção avançada desligada**, painel amplo com ícones e rótulos, espaçamento entre botões, divisor entre anotações e ações de cópia/seleção e cores do tema claro/escuro; a posição é configurável em **Configurações do visualizador** para seguir o PDF (acompanhando o trecho ao rolar/arrastar, inclusive saindo da área visível sem grudar na toolbar) ou ficar fixa na tela. Na **seleção avançada** (sempre ativa no mobile e opcional no desktop), caixa compacta somente com ícones de copiar, marcar, selecionar tudo e três pontinhos, com ações extras (como "Anotar") no menu dos três pontinhos; ela aparece acima da seleção, desce quando falta espaço em cima e centraliza na área visível em seleções grandes demais para caber acima ou abaixo, sumindo enquanto o usuário arrasta as alças de seleção. Em todos os modos ignora arrastos e o menu só fecha com clique fora, ação escolhida ou `Esc` |
| Anotações | Seleção de texto → **Anotar** no menu de contexto abre o diálogo de nome e salva em `<suporte>/annotations/annotations.json`; o lápis na AppBar abre o painel lateral direito no desktop ou uma folha inferior no celular (`MobileAnnotationsOverlay`/`MobileAnnotationsPanel`), com cards (nome, página e horário estático) que navegam até o trecho da marcação vinculada (ou à página salva, sem geometria). Cada anotação também cria uma marcação vinculada. Detalhes em [Anotações de texto](ux_annotations.md) |
| Marcações (marca-texto) | Seleção → **Marcar** no menu de contexto cria ou remove um destaque livre; a AppBar abre a lista de marcações; salvar uma anotação cria um destaque vinculado. A geometria é persistida em `<suporte>/markings/markings.json` e repintada sobre o PDF em qualquer zoom. Detalhes em [Marcações de texto](ux_markings.md) |
| Zoom | Botões −/+ em passos de 25%, faixa de 100% a 300%; clicar no percentual volta a 100% |
| Zoom pelo teclado | `Ctrl/Cmd +` (`=` ou `+` do teclado numérico) aumenta, `Ctrl/Cmd -` diminui e `Ctrl/Cmd 0` volta a 100%, usando os mesmos passos e limites da barra, com o viewer ou os botões focados |
| Páginas | Botões ◀/▶ e indicador `atual / total`, sincronizados com o scroll; clicar no indicador abre um card compacto acima dos botões de página com campo numérico que aceita apenas uma página existente (1 até o total do documento) e navega até ela |
| Layout | Barra se adapta à largura (scroll horizontal em telas estreitas) |
| Feedback | Indicador de carregamento ao abrir o arquivo e overlay bloqueante (`BlockingWaitOverlay`) ao trocar de PDF |

### Componentes e arquivos

| Componente | Arquivo | Responsabilidade |
|---|---|---|
| Página | [`lib/features/viewer/presentation/viewer_page.dart`](../../lib/features/viewer/presentation/viewer_page.dart) | Scaffold, AppBar com lápis que ativa/desativa as anotações, escolhe `AnnotationsOverlay` (desktop) ou `MobileAnnotationsOverlay` (celular) no `Stack` do corpo, composição do viewer + barra, bloqueio na troca de PDF, callbacks e debounce da página |
| Painel mobile | [`lib/mobile/annotations/mobile_annotations_overlay.dart`](../../lib/mobile/annotations/mobile_annotations_overlay.dart) | Folha inferior de anotações do celular, com puxador visual e botão de fechar |
| Estado | [`lib/features/viewer/domain/pdf_engine.dart`](../../lib/features/viewer/domain/pdf_engine.dart) | `PdfEngine` (`ChangeNotifier`): documento, `loadSelection`, página inicial, erro de abertura, ferramenta, zoom, página, `goToPage` e `goToArea` usados pela navegação compartilhada de marcações e anotações |
| Resultado da seleção | [`lib/features/viewer/domain/pdf_selection.dart`](../../lib/features/viewer/domain/pdf_selection.dart) | `PdfSelectionResult` (cancelado/falha/sucesso) e `PdfPicker` |
| Seletor + validação | [`lib/features/viewer/data/pdf_file_picker.dart`](../../lib/features/viewer/data/pdf_file_picker.dart) | `pickValidatedPdf` e `validatePdfPath` (extensão, existência e não vazio) |
| Overlay de bloqueio | [`lib/core/widgets/blocking_wait_overlay.dart`](../../lib/core/widgets/blocking_wait_overlay.dart) | `ModalBarrier` + progresso + mensagem |
| Avisos flutuantes | [`lib/core/widgets/floating_message.dart`](../../lib/core/widgets/floating_message.dart) | `showFloatingMessage`/`FloatingMessageToast`: card flutuante no `Overlay` com fade de entrada e saída simples, substituição do aviso ativo, `IgnorePointer` e cores do tema claro/escuro |
| Ferramentas | [`lib/features/viewer/domain/pdf_tool.dart`](../../lib/features/viewer/domain/pdf_tool.dart) | Enum `PdfTool` |
| Injeção | [`lib/features/viewer/presentation/pdf_engine_provider.dart`](../../lib/features/viewer/presentation/pdf_engine_provider.dart) | `InheritedNotifier` que expõe a engine aos widgets |
| Seleção (linha/parágrafo) | [`lib/features/viewer/domain/selection/text_selection_range.dart`](../../lib/features/viewer/domain/selection/text_selection_range.dart) | `findClosestTextIndex`, `selectLineAt` e `selectParagraphAt`: localiza o caractere clicado e monta o intervalo de texto por geometria/quebras |
| Seleção (comportamento) | [`lib/features/viewer/domain/selection_behavior.dart`](../../lib/features/viewer/domain/selection_behavior.dart) | `PdfSelectionBehavior`: resolve se a seleção avançada está ativa (forçada no mobile, opcional no desktop), o formato efetivo das alças e o uso do menu compacto |
| Alças de seleção (modelo) | [`lib/features/viewer/domain/selection_handle_shape.dart`](../../lib/features/viewer/domain/selection_handle_shape.dart) | `PdfSelectionHandleShape { circular, triangular, square }` usado quando a seleção avançada está ativa |
| Alças de seleção (pintura) | [`lib/features/viewer/presentation/render/pdf_selection_handles.dart`](../../lib/features/viewer/presentation/render/pdf_selection_handles.dart) | `buildPdfSelectionHandle`: desenha as alças circular/triangular/quadrada com cores do tema e estado normal/arrastando/hover; usado via `buildPdfViewerParams` quando o `PdfSelectionBehavior` traz um formato. Também define `PdfSelectionHandleOverlay`, que posiciona e arrasta as duas alças fora do toque (mouse, caneta e seleção programática) com o mesmo desenho |
| Opção das alças | [`lib/features/settings/presentation/widgets/viewer_settings/selection_handle_settings.dart`](../../lib/features/settings/presentation/widgets/viewer_settings/selection_handle_settings.dart) | Seletor Circular/Triangular/Quadrada exibido no celular e no desktop com seleção avançada ativa |
| Opção mobile da barra de pintura | [`lib/features/settings/presentation/widgets/viewer_settings/drawing_bar_settings.dart`](../../lib/features/settings/presentation/widgets/viewer_settings/drawing_bar_settings.dart) | Seletor Esquerda/Direita exibido apenas no celular |
| Sequência de cliques | [`lib/features/viewer/domain/selection/click_sequence.dart`](../../lib/features/viewer/domain/selection/click_sequence.dart) | `ClickSequenceTracker`: 3 cliques = linha, 4+ = parágrafo, com limite de tempo/distância |
| Controller de seleção | [`lib/features/viewer/presentation/selection/pdf_selection_controller.dart`](../../lib/features/viewer/presentation/selection/pdf_selection_controller.dart) | Estado/ações de seleção: cliques múltiplos, limpeza imediata no `pointer up` do clique simples (ignorando arrastos, long press, cancelamentos e cliques no menu de contexto), supressão do tap que limparia a seleção, linha/parágrafo, copiar, selecionar tudo, limpar, `selectedText()` e `selectedMarkup()` (texto + geometria por página); recebe callbacks de mensagem/clipboard para ser testável; identifica cada abertura do menu de contexto por sessão; expõe as âncoras da seleção e o arraste das alças compartilhadas (`beginSelectionHandleDrag`/`updateSelectionHandleDrag`/`endSelectionHandleDrag`) e decide entre alças nativas de toque e a sobreposição do app |
| Atalhos do leitor | [`lib/features/viewer/presentation/input/pdf_viewer_key_handler.dart`](../../lib/features/viewer/presentation/input/pdf_viewer_key_handler.dart) | Traduz teclas do `PdfViewer` em zoom (`input/keyboard_zoom.dart`), `Esc` para limpar seleção e `Ctrl/Cmd+C`/`A` para copiar/selecionar tudo |
| Geometria da seleção | [`lib/features/viewer/domain/selection/selection_markup.dart`](../../lib/features/viewer/domain/selection/selection_markup.dart) | `SelectionMarkup`/`SelectionSpan`: texto selecionado e retângulos em coordenadas do PDF |
| Geometria da seleção (cálculo) | [`lib/features/viewer/presentation/selection/selection_geometry.dart`](../../lib/features/viewer/presentation/selection/selection_geometry.dart) | Âncoras do menu e das alças, mapeamento documento→texto e seleção de linha/parágrafo |
| Arraste de alças | [`lib/features/viewer/presentation/selection/selection_handle_drag_controller.dart`](../../lib/features/viewer/presentation/selection/selection_handle_drag_controller.dart) | Estado e aplicação assíncrona do arraste das alças nativas e da sobreposição |
| Desenho (estado) | [`lib/features/drawing/domain/drawing_controller.dart`](../../lib/features/drawing/domain/drawing_controller.dart) | `DrawingController` (`ChangeNotifier`): ferramentas, cor, espessura, borracha, desfazer e persistência por documento |
| Desenho (apresentação) | [`lib/features/drawing/presentation/`](../../lib/features/drawing/presentation/) | `DrawingBar`, `DrawingInputLayer`, `DrawingPaint` e `DrawingScope` |
| Contrato de pintura | [`lib/features/markings/domain/marking_overlay.dart`](../../lib/features/markings/domain/marking_overlay.dart) | `MarkingOverlaySpan` e `MarkingOverlayBuilder`: o viewer recebe marcações sem importar a feature `markings` |
| Menu de contexto | [`lib/features/viewer/presentation/selection/pdf_selection_menu.dart`](../../lib/features/viewer/presentation/selection/pdf_selection_menu.dart) | `buildPdfSelectionContextMenu`: painel com `Align` na raiz, posição configurável (`followPdf`) para acompanhar o documento sem prender o menu nas bordas ou na toolbar, ou ficar congelada na tela por sessão, fechamento por `TapRegion` em clique fora (ignorando arrasto) ou ação, cores de `ColorScheme`, omissão de cópia sem permissão e inclusão condicional de cada ação; no desktop padrão, botões com ícone e rótulo e divisor entre os grupos de anotações ("Marcar"/"Anotar") e cópia/seleção ("Copiar"/"Selecionar tudo"); na seleção avançada (`advanced: true`), caixa compacta somente com ícones ("Copiar", "Marcar", "Selecionar tudo" e três pontinhos com "Anotar") e posicionamento automático acima, abaixo ou centralizado na área visível da seleção |
| Anotações (modelo/estado) | [`lib/features/annotations/domain/annotation.dart`](../../lib/features/annotations/domain/annotation.dart) e [`annotations_controller.dart`](../../lib/features/annotations/domain/annotations_controller.dart) | `Annotation` (JSON) e `AnnotationsController` (`ChangeNotifier`) com fila de gravação e filtro por documento |
| Anotações (persistência) | [`lib/features/annotations/data/json_annotations_repository.dart`](../../lib/features/annotations/data/json_annotations_repository.dart) | Grava/lê `<suporte>/annotations/annotations.json`; memória apenas em testes |
| Anotações (painel) | [`lib/features/annotations/presentation/widgets/`](../../lib/features/annotations/presentation/widgets/) | `AnnotationsPanel` (camada lateral direita abaixo da AppBar), `AnnotationCard` e `AnnotationNameDialog` (todos os componentes da feature) |
| Marcações (modelo/estado) | [`lib/features/markings/domain/marking.dart`](../../lib/features/markings/domain/marking.dart) e [`markings_controller.dart`](../../lib/features/markings/domain/markings_controller.dart) | `Marking`/`MarkingMode`/`MarkingColor` e `MarkingsController` com fila de gravação, filtro por documento e remoção por anotação |
| Marcações (persistência) | [`lib/features/markings/data/json_markings_repository.dart`](../../lib/features/markings/data/json_markings_repository.dart) | Grava/lê `<suporte>/markings/markings.json`; não há repositório de produção em memória |
| Renderização | [`lib/features/viewer/presentation/render/pdf_render_view.dart`](../../lib/features/viewer/presentation/render/pdf_render_view.dart) | Ciclo de vida/assinatura estrutural, uso de `PdfViewer.file`, `initialPageNumber`, tema de seleção, `PdfSelectionBehavior` para menu/alças, listeners de ponteiro (`down`/`move`/`up`/`cancel`) para seleção rápida, pintura de marcações/desenho via `pagePaintCallbacks` e camada `DrawingInputLayer` quando a ferramenta **Desenhar** está ativa |
| Parâmetros do viewer | [`lib/features/viewer/presentation/render/pdf_viewer_params.dart`](../../lib/features/viewer/presentation/render/pdf_viewer_params.dart) | `buildPdfViewerParams` (cache, seleção via `PdfSelectionBehavior`, atalhos, menu e ciclo de vida do documento) e `buildMarkingPaintCallbacks` (`pagePaintCallbacks`) |
| AppBar do leitor | [`lib/features/viewer/presentation/widgets/viewer_app_bar.dart`](../../lib/features/viewer/presentation/widgets/viewer_app_bar.dart) | `ViewerAppBar`: nome do arquivo e lápis que ativa/desativa anotações, ouvindo engine e estado do painel |
| Barra sobre o PDF | [`lib/features/viewer/presentation/widgets/toolbar_overlay.dart`](../../lib/features/viewer/presentation/widgets/toolbar_overlay.dart) | `ToolbarOverlay`: posiciona a `FloatingToolbar` somente quando há documento aberto e repassa a opacidade e o desfoque do fundo |
| Aparência das camadas | [`lib/features/viewer/domain/overlay_appearance.dart`](../../lib/features/viewer/domain/overlay_appearance.dart) | `ViewerOverlayAppearance`: opacidade e desfoque de barra, painel de desempenho e menu de seleção, injetada pelo `app/` via `ValueListenable` em `PdfViewerPage` |
| Desfoque das camadas | [`lib/features/viewer/presentation/widgets/overlay_blur.dart`](../../lib/features/viewer/presentation/widgets/overlay_blur.dart) | `OverlayBlur`: `BackdropFilter` condicional usado pela barra, painel de desempenho, menu de seleção e painel de anotações, sempre recortado pela forma (`ClipRRect` no arredondamento ou `ClipRect`) para o desfoque não ultrapassar a borda |
| Estados do viewer | [`lib/features/viewer/presentation/widgets/pdf_viewer_states.dart`](../../lib/features/viewer/presentation/widgets/pdf_viewer_states.dart) | `PdfViewerLoadingState` e `PdfViewerEmptyState` (estado vazio e erro com ação de abrir outro PDF) |
| Home | [`lib/features/home/presentation/home_page.dart`](../../lib/features/home/presentation/home_page.dart) | Tela inicial, "Abrir PDF" e composição das seções de biblioteca, descoberta, favoritos e recentes |
| Histórico | [`lib/features/history/domain/reading_history.dart`](../../lib/features/history/domain/reading_history.dart) | Estado/persistência do histórico (SQLite local) |
| Barra | [`lib/features/viewer/presentation/widgets/floating_toolbar.dart`](../../lib/features/viewer/presentation/widgets/floating_toolbar.dart) | Barra flutuante, grupos de botões, indicador de página clicável |
| Botões | [`lib/features/viewer/presentation/widgets/toolbar_button.dart`](../../lib/features/viewer/presentation/widgets/toolbar_button.dart) | `ToolbarButton` (com animação opcional de pulso), `ToolbarLabel`, `ToolbarDivider` |
| Ir para página | [`lib/features/viewer/presentation/widgets/page_jump_card.dart`](../../lib/features/viewer/presentation/widgets/page_jump_card.dart) | `PageJumpCard`: card com campo numérico acima dos botões de página, com validação de página existente antes de chamar `PdfEngine.goToPage` |
| Atalhos de zoom | [`lib/features/viewer/presentation/input/keyboard_zoom.dart`](../../lib/features/viewer/presentation/input/keyboard_zoom.dart) | `handleZoomShortcut`: `Ctrl/Cmd` + `+`/`-`/`0` chamam `zoomIn`/`zoomOut`/`resetZoom` |

### Fluxo de abertura

1. Na Home, "Abrir PDF" bloqueia a interface com `BlockingWaitOverlay` e chama
   `pickValidatedPdf()` (`file_picker` somente `.pdf`). Só com `PdfSelectionSuccess`
   o app empurra `PdfViewerPage(initialSelection)`; cancelar ou falhar fica na Home
   (erro em card flutuante de aviso). Um item recente passa por `validatePdfPath` antes de abrir.
2. O `PdfViewerPage` recebe a seleção já validada, chama `PdfEngine.loadSelection()`
   e guarda o `File` local do documento.
3. Dentro do viewer, os botões dos estados vazio/erro ("Selecionar arquivo PDF" /
   "Abrir outro PDF") também bloqueiam o app durante a seleção/validação e só
   substituem o documento atual depois de um `PdfSelectionSuccess`; cancelar/falhar
   mantém o documento/estado anterior e mostra o erro em card flutuante de aviso. A AppBar do
   leitor tem o título (com a seta de voltar) e o botão de lápis que abre o painel
   lateral direito de anotações.
4. `PdfRenderView` usa `PdfViewer.file` com o caminho local e passa
   `initialPageNumber` para retomar a página.
5. O viewer devolve `onViewerReady` e `onPageChanged`, e o listener do controller
   informa o zoom; tudo sincroniza a engine (contagem de páginas, página atual, zoom).
6. A `PdfViewerPage` avisa o app quando o documento local fica pronto
   (`onDocumentOpened`) e quando a página muda (`onProgressChanged`, com debounce de
   400 ms e flush ao fechar/sair); o `ReadingHistoryRecorder` grava no
   `ReadingHistory`.
7. Se o arquivo sumir entre a validação e o carregamento, a engine expõe `loadError`
   e o viewer mostra "Arquivo não encontrado" com botão para abrir outro PDF.
8. A barra flutuante reage ao estado da engine.

### Fluxo de anotações

1. Com a ferramenta **Selecionar texto** ativa, selecionar um trecho e escolher
   **Anotar** no menu de contexto (o item só aparece quando há seleção e o leitor
   recebeu o callback de anotação do app).
2. O texto e a geometria da seleção são lidos por
   `PdfSelectionController.selectedMarkup()`, o app abre `AnnotationNameDialog` com
   a prévia e a página do trecho, e salva no `AnnotationsController` (JSON local no
   diretório de suporte do app). Em seguida o app cria uma marcação
   `MarkingMode.annotation` vinculada à anotação.
3. O lápis da AppBar ativa/desativa o painel de anotações, renderizado como uma
   camada no `Stack` do corpo (abaixo da AppBar, sem deslocar o viewer). O
   `AnnotationsPanel` escuta o controller e mostra os cards do documento atual com
   nome, página, horário estático e prévia do trecho.
4. Tocar em um card desativa o painel e chama o mesmo destino de navegação das
   marcações: localiza a marcação vinculada e foca o primeiro retângulo com
   `PdfEngine.goToArea` (ou cai em `goToPage(annotation.page)` quando não há
   geometria), mantendo o zoom relativo atual.
5. Excluir pelo botão de lixeira remove a anotação e, pelo callback do app, as
   marcações vinculadas a ela.

Detalhes de dados e arquivos em [Anotações de texto](ux_annotations.md) e
[Implementação das anotações](../doc_architecture/annotations.md).

### Fluxo de marcações

1. Com a ferramenta **Selecionar texto** ativa, selecionar um trecho.
2. Para uma marcação livre, escolher **Marcar** no menu de contexto. O
   `PdfRenderView` lê `selectedMarkup()` e entrega o texto + geometria ao app.
3. Se o trecho já estiver marcado, as marcações livres sob a seleção são
   removidas, sem pedir cor. Caso contrário, só as áreas novas são salvas em
   `<suporte>/markings/markings.json`. As regras completas estão em
   [Marcações de texto](ux_markings.md).
4. Para uma marcação vinculada, salvar uma anotação: o app cria a marcação com
   `MarkingMode.annotation` e `annotationId`, assumindo o que estava marcado como
   livre.
5. O `MarkingsController` notifica o `Listenable` injetado no viewer; o
   `PdfRenderView` reconstrói o `PdfViewer` e o `pagePaintCallbacks` repinta os
   retângulos sobre cada página visível, acompanhando zoom e scroll.
6. Ao reabrir o documento, `MarkingsController.load()` lê o JSON e a mesma pintura
   é aplicada sem armazenar as marcações na memória do renderizador.

Detalhes em [Marcações de texto](ux_markings.md) e
[Implementação das marcações](../doc_architecture/markings.md).

### Limitações conhecidas

- **Sem abas**: apenas um documento por vez.
- **Histórico validado no desktop Linux/Windows e Android**: a persistência
  SQLite no mobile foi validada em aparelho Android; a validação em iOS ainda
  depende de teste manual no aparelho.
- **Zoom não é restaurado** ao retomar pelo histórico (apenas a página).
- **Pan é passivo**: a ferramenta "mover" só desativa a seleção; não há arrasto livre
  da página com o mouse (a rolagem é a do viewer).
- **Marca-texto**: marcação livre e vinculada, escolha de cores e lista de
  marcações já existem; as marcações de texto ainda não têm borracha nem edição
  (a borracha existente é do desenho livre, em `features/drawing`).
- **Seleção por linha/parágrafo é por página e heurística**: triplo/quádruplo clique
  não atravessa páginas; o parágrafo é inferido por quebras de linha e geometria dos
  caracteres (linha vazia, espaçamento, indentação ou linha curta com limiar
  `max(3 × altura da linha, 20% da largura da coluna)`), sem metadados de
  parágrafo do PDF. PDFs escaneados sem camada de texto não selecionam.
  A cobertura de testes inclui parágrafo de uma linha, longo em várias linhas,
  parágrafos consecutivos, início no meio do parágrafo e texto com pontuação,
  espaços internos e blocos distintos
  (`test/features/viewer/text_selection_range_test.dart`).
- **Sem busca, sumário ou miniaturas.**
- **Zoom limitado a 300%**: teto para conter o consumo de memória (ver
  [Tratamento de Memória](../doc_render/memory_manager.md)).

## 🎨 Visão de produto

A interface de leitura foi concebida sob o conceito de ambiente de estudos flexível e maleável, permitindo a ocultação ou expansão de painéis conforme a necessidade de foco do usuário.

No desktop, o layout organiza-se em três blocos dinâmicos: abas superiores em estilo navegador para alternar entre múltiplos PDFs, uma barra lateral esquerda colapsável para sumários e miniaturas, e uma barra lateral direita dedicada a notas e resumos. O canvas central de renderização integra interações inteligentes diretamente com o texto selecionado, disparando menus pop-up para grifos coloridos, pesquisas rápidas e envio de citações diretamente para o caderno de estudos. O aplicativo conta com o Modo Zen, que oculta todas as barras de ferramentas por meio de transições suaves, restabelecendo o foco absoluto na leitura e reexibindo os controles apenas com a aproximação do cursor do mouse nas bordas da tela.

Inspirada na interface limpa do Figma, uma barra de ferramentas flutuante com cantos arredondados e efeito de vidro fosco centraliza os comandos principais na base ou no topo do canvas de leitura. Esta barra permite a alternância rápida entre a ferramenta de mão (pan), seleção de texto, marca-texto colorido, borracha e controles de zoom. Ela também abriga uma ferramenta de desenho livre baseada em canvas nativo, permitindo anotações diretamente nas margens das páginas.

No ambiente mobile, a ergonomia do toque e a memória muscular guiaram a criação de duas propostas de interação totalmente customizáveis pelo usuário nas configurações. A primeira alternativa consiste em um botão flutuante expansível que se abre em leque, mantendo o visual totalmente limpo. A segunda alternativa é um seletor em carrossel horizontal fixo na base, onde o usuário desliza o dedo entre as posições para alternar as ferramentas com respostas de vibração tátil.

### 💻 Comportamento Desktop (planejado)

- **Divisão de Painéis (Três Blocos):**
  1. **Superior:** Abas de documentos para alternar entre múltiplos PDFs abertos concorrentemente.
  2. **Lateral Esquerdo (Colapsável):** Exibição de sumários (TOC) e miniaturas das páginas.
  3. **Lateral Direito (Colapsável):** Painel dedicado a anotações, notas e resumos de estudo.
- **Modo Zen:** Ocultação completa das barras de ferramentas por transição de opacidade/animação suave. Os controles reaparecem via listener ao aproximar o ponteiro do mouse das bordas da tela.

### 🛠️ Barra de Ferramentas Flutuante

**Implementado hoje:**

- Estilo pílula com `BackdropFilter` (vidro fosco), borda sutil e sombra.
- Grupos separados por divisores: `[mover] [selecionar] [desenhar] | [−] 100% [+] | [◀] 3 / 12 [▶]`.
- Botão **Desenhar** com barra de pintura contextual para lápis, borracha, cores, espessura, raio da borracha e desfazer.
- Botão desabilitado (opacidade reduzida) quando a ação não é possível
  (zoom no limite, primeira/última página).
- Clique no percentual restaura o zoom para 100%.
- Atalhos `Ctrl/Cmd +`/`-`/`0` também alteram o zoom (mesmos passos e limites),
  recebidos pelo `PdfViewer` (`onKey`) e por um `Focus` que envolve a página para
  continuar funcionando quando o foco está nos botões.
- Scroll horizontal automático quando a tela é estreita.

**Planejado:** posição configurável da barra (base ou topo) e ocultação
automática no Modo Zen.

### 📱 Ergonomia Mobile (planejado)

O usuário poderá alternar entre duas propostas de interação nas configurações do app:

1. **Menu em Leque:** um `FloatingActionButton` expansível que abre as ferramentas em arco, mantendo a tela limpa.
2. **Carrossel Horizontal:** barra fixa na base com scroll horizontal por arraste e resposta tátil (*Haptic Feedback*) ao alternar ferramentas.

## Próximos passos

- [ ] Abas de múltiplos documentos (uma `PdfEngine` por aba)
- [x] Painel lateral direito de anotações de texto persistidas em JSON
- [x] Marca-texto livre e vinculado às anotações, com geometria persistida em JSON
- [x] Seleção avançada compartilhada entre mobile e desktop, com alças de seleção personalizáveis (JSON)
- [x] Seleção de parágrafo abrangendo o parágrafo inteiro com testes dedicados
- [ ] Sumário, miniaturas e edição de anotações (exclusão pelo card já implementada)
- [x] Desenho livre com lápis, cores, espessura, borracha e desfazer
- [ ] Modo Zen
- [ ] Arrastar e soltar arquivo na janela
- [ ] Abrir o PDF de exemplo em `test/fixtures/pdftest.pdf`
