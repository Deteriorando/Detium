[← Voltar ao índice](../README.md)

# Renderizador de PDF

> **Status:** ✅ implementado com **pdfrx/PDFium**; a seção final registra a direção futura.

## Implementação atual

A renderização é delegada ao pacote **`pdfrx`**, que usa o **PDFium** via FFI.
Não há motor próprio no projeto.

A versão está fixada em **2.13.1** no `pubspec.yaml`: é a versão em que as medições de
memória foram feitas e a série 3.x (recém-lançada) reorganizou a API de layout/zoom.
Atualizar é possível, mas exige revalidar os números de memória.

| Plataforma | Widget usado | Entrada |
|---|---|---|
| Desktop/mobile | `PdfViewer.file(String path)` | caminho do arquivo escolhido no `file_picker` |

O widget é montado em `lib/features/viewer/presentation/render/pdf_render_view.dart` com:

- `controller`: o mesmo `PdfViewerController` da `PdfEngine` (zoom e páginas);
- `maxImageBytesCachedOnMemory`: **64 MB** de orçamento para páginas rasterizadas
  (`PdfEngine.imageCacheBudgetBytes`);
- `textSelectionParams.enabled`: derivado de `PdfEngine.isSelection`;
- `onViewerReady`: informa a contagem de páginas;
- `onPageChanged`: sincroniza a página atual;
- `onKey` + `keyHandlerParams.autofocus`: os atalhos de zoom (`keyboard_zoom.dart`)
  são interceptados pelo `PdfViewerKeyHandler` antes dos atalhos internos do pdfrx e
  chamam a `PdfEngine`, para respeitar passos/limites e manter o rótulo sincronizado.
  O mesmo handler encaminha `Esc` (limpar seleção) e `Ctrl/Cmd+C`/`A` (copiar/selecionar
  tudo) ao `PdfSelectionController`. Um `Focus` na `PdfViewerPage` repete o tratamento
  de zoom para quando o foco está nos botões.
- `onGeneralTap` e `Listener.onPointerDown`: o `PdfSelectionController` concentra a
  contagem de cliques (palavra/linha/parágrafo), a supressão do tap após seleção
  múltipla e as operações de cópia/seleção total; o menu de contexto pt-BR fica em
  `selection/pdf_selection_menu.dart` (`buildPdfSelectionContextMenu`).
- `pagePaintCallbacks`: pinta as marcações de texto (`markingsOverlayBuilder`) e,
  por cima delas, os traços de desenho livre (`buildDrawingPaintCallback`), em
  coordenadas do PDF para acompanhar zoom e rolagem sem armazenar rasterização.
- `onGeneralTap`, `Listener.onPointerDown`, `PdfViewerParams` e os callbacks de
  pintura são ligados apenas quando há ferramenta/seleção/desenho aplicável; os
  overlays de alças, menu de contexto e doodle ficam nas camadas externas do
  `PdfViewerPage`/`PdfRenderView`.
- O `PdfRenderView` cuida apenas do ciclo de vida/assinatura estrutural, escolha da
  fonte (`uri`/`file`/`data`), tema de seleção e ligação desses colaboradores; os
  estados de carregamento/vazio/erro ficam em `widgets/pdf_viewer_states.dart`.

O zoom é sincronizado pelo listener do próprio controller (é um
`ValueListenable<Matrix4>`): a `PdfEngine` converte a escala absoluta do PDFium
(`currentZoom`) para um nível **relativo** ao enquadramento inicial — 100% = página
ajustada à janela. Assim o rótulo e o limite de 300% não dependem do tamanho da
página ou da janela.

A chave do widget combina a `documentRevision` da engine com o caminho do
documento, garantindo que trocar de documento recrie o viewer e que notificações
de página/zoom **não** o recriem.

### Navegação entre páginas

`controller.goToPage` do pdfrx **reduz o zoom** para caber a página inteira. Para
preservar o zoom escolhido, a engine calcula a matriz de destino com
`calcMatrixFor(pageLayout.center, zoom: base * nível)` e chama `controller.goTo`.

### Licença

O `pdfrx` é **MIT** e o PDFium é BSD-3-Clause: não há chave, registro ou aviso de
avaliação. (Antes o projeto usava o Syncfusion, que exigia registrar a Community
License.)

### Limitações relevantes

- O `pdfrx` não renderiza marcações nem desenho livre por conta própria: o Detium
  usa `pagePaintCallbacks` e a camada de entrada `DrawingInputLayer` sobre o PDF.
- O desenho é uma feature separada (`features/drawing`), com traços persistidos em
  JSON por documento e ferramenta de borracha própria; marcações e anotações usam
  `features/markings` e `features/annotations`.
- Trocar `params` do viewer (por exemplo `textSelectionParams`) recria o estado de
  seleção; por isso a assinatura estrutural inclui `isSelection`.
- O viewer é reconstruído apenas quando o documento/ferramenta muda; o custo de
  notificações foi reduzido com `ListenableBuilder` locais e throttle de zoom
  (ver [Problemas](../Problemas.md)).

## Fluxo resumido

```
file_picker ──> PdfEngine (File)
                     │
                     ├─> PdfRenderView (PdfViewer)
                     │        │ onViewerReady / onPageChanged
                     │        └─ listener do controller (zoom)
                     └────────┴─> PdfEngine (página, total, zoom) ──> FloatingToolbar
```

## Direção futura

- Encapsular o renderizador atrás de uma interface (`PdfRenderer`) para permitir
  trocar a biblioteca sem tocar na apresentação.
- Avaliar um motor próprio/alternativo apenas se as limitações acima bloquearem
  funcionalidades centrais (anotações, modo escuro real, miniaturas).
- Pré-renderização de páginas visíveis + cache para abertura mais rápida
  (ver [Tratamento de Memória](memory_manager.md)).
