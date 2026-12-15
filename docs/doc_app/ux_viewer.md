[← Voltar ao índice](../README.md)

# Módulo de Visualização do PDF e Ferramentas (Viewer Feature)

> **Status:** ✅ funcional (MVP). Abre PDFs, navega páginas, aplica zoom e alterna entre mover e selecionar texto.
> O restante desta página separa o que **já existe** do que é **visão de produto**.

## ✅ Estado atual (implementado)

| Recurso | Comportamento |
|---|---|
| Abrir PDF | Botão de pasta na AppBar ou botão central quando não há documento |
| Fechar PDF | Botão ✕ na AppBar chama `PdfEngine.clear()` e libera o documento/URL |
| Renderização | `PdfViewer` do pdfrx (arquivo local no desktop; Blob URL na web) |
| Barra flutuante | Pílula com blur (`BackdropFilter`), aparece somente com documento aberto |
| Ferramenta mover (pan) | Desativa a seleção de texto; a navegação usa scroll/arrasto do viewer |
| Ferramenta seleção | `textSelectionParams.enabled: true`; permite selecionar e copiar texto |
| Zoom | Botões −/+ em passos de 25%, faixa de 100% a 300%; clicar no percentual volta a 100% |
| Páginas | Botões ◀/▶ e indicador `atual / total`, sincronizados com o scroll |
| Layout | Barra se adapta à largura (scroll horizontal em telas estreitas) |
| Feedback | Indicador de carregamento ao abrir o arquivo |

### Componentes e arquivos

| Componente | Arquivo | Responsabilidade |
|---|---|---|
| Página | [`lib/features/viewer/presentation/viewer_page.dart`](../../lib/features/viewer/presentation/viewer_page.dart) | Scaffold, AppBar, composição do viewer + barra |
| Estado | [`lib/features/viewer/domain/pdf_engine.dart`](../../lib/features/viewer/domain/pdf_engine.dart) | `PdfEngine` (`ChangeNotifier`): documento, ferramenta, zoom, página |
| Ferramentas | [`lib/features/viewer/domain/pdf_tool.dart`](../../lib/features/viewer/domain/pdf_tool.dart) | Enum `PdfTool` |
| Blob web | [`lib/features/viewer/data/pdf_blob.dart`](../../lib/features/viewer/data/pdf_blob.dart) | Import condicional para criar/revogar Blob URL |
| Injeção | [`lib/features/viewer/presentation/pdf_engine_provider.dart`](../../lib/features/viewer/presentation/pdf_engine_provider.dart) | `InheritedNotifier` que expõe a engine aos widgets |
| Renderização | [`lib/features/viewer/presentation/pdf_render_view.dart`](../../lib/features/viewer/presentation/pdf_render_view.dart) | `PdfViewer.uri` / `.file` / `.data` + callbacks |
| Barra | [`lib/features/viewer/presentation/widgets/floating_toolbar.dart`](../../lib/features/viewer/presentation/widgets/floating_toolbar.dart) | Barra flutuante e grupos de botões |
| Botões | [`lib/features/viewer/presentation/widgets/toolbar_button.dart`](../../lib/features/viewer/presentation/widgets/toolbar_button.dart) | `ToolbarButton`, `ToolbarLabel`, `ToolbarDivider` |

### Fluxo de abertura

1. `PdfEngine.selectAndLoad()` chama o `file_picker` (somente `.pdf`).
2. No desktop, guarda o `File`; na web (`kIsWeb`), cria um Blob URL a partir dos bytes (fallback: guarda os bytes em `Uint8List`).
3. `PdfRenderView` escolhe `PdfViewer.file`, `PdfViewer.uri` ou `PdfViewer.data`.
4. O viewer devolve `onViewerReady` e `onPageChanged`, e o listener do controller
   informa o zoom; tudo sincroniza a engine (contagem de páginas, página atual, zoom).
5. A barra flutuante reage ao estado da engine.

### Limitações conhecidas

- **Sem abas**: apenas um documento por vez.
- **Pan é passivo**: a ferramenta "mover" só desativa a seleção; não há arrasto livre
  da página com o mouse (a rolagem é a do viewer).
- **Sem anotações**: marca-texto, borracha e desenho ainda não existem.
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
  1. **Superior:** Abas estilo navegador web para alternar entre múltiplos PDFs abertos concorrentemente.
  2. **Lateral Esquerdo (Colapsável):** Exibição de sumários (TOC) e miniaturas das páginas.
  3. **Lateral Direito (Colapsável):** Painel dedicado a anotações, notas e resumos de estudo.
- **Modo Zen:** Ocultação completa das barras de ferramentas por transição de opacidade/animação suave. Os controles reaparecem via listener ao aproximar o ponteiro do mouse das bordas da tela.

### 🛠️ Barra de Ferramentas Flutuante

**Implementado hoje:**

- Estilo pílula com `BackdropFilter` (vidro fosco), borda sutil e sombra.
- Grupos separados por divisores: `[mover] [selecionar] | [−] 100% [+] | [◀] 3 / 12 [▶]`.
- Botão desabilitado (opacidade reduzida) quando a ação não é possível
  (zoom no limite, primeira/última página).
- Clique no percentual restaura o zoom para 100%.
- Scroll horizontal automático quando a tela é estreita.

**Planejado:** marca-texto colorido, borracha e canvas de desenho livre; posição
configurável (base ou topo) e ocultação automática no Modo Zen.

### 📱 Ergonomia Mobile (planejado)

O usuário poderá alternar entre duas propostas de interação nas configurações do app:

1. **Menu em Leque:** um `FloatingActionButton` expansível que abre as ferramentas em arco, mantendo a tela limpa.
2. **Carrossel Horizontal:** barra fixa na base com scroll horizontal por arraste e resposta tátil (*Haptic Feedback*) ao alternar ferramentas.

## Próximos passos

- [ ] Abas de múltiplos documentos (uma `PdfEngine` por aba)
- [ ] Painéis de sumário/miniaturas e notas
- [ ] Ferramentas de anotação (marca-texto, borracha, desenho)
- [ ] Modo Zen
- [ ] Arrastar e soltar arquivo na janela
- [ ] Abrir o PDF de exemplo em `assets/pdf/pdftest.pdf`
