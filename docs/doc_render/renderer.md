[← Voltar ao índice](../README.md)

# Renderizador de PDF

> **Status:** 📝 documenta a implementação atual (**pdfrx/PDFium**) e a direção futura.

## Implementação atual

A renderização é delegada ao pacote **`pdfrx`**, que usa **PDFium** (o mesmo motor do
Chrome) via FFI. Não há motor próprio no projeto.

A versão está fixada em **2.13.1** no `pubspec.yaml`: é a versão em que as medições de
memória foram feitas e a série 3.x (recém-lançada) reorganizou a API de layout/zoom.
Atualizar é possível, mas exige revalidar os números de memória.

| Plataforma | Widget usado | Entrada |
|---|---|---|
| Desktop/mobile | `PdfViewer.file(String path)` | caminho do arquivo escolhido no `file_picker` |
| Web | `PdfViewer.uri(Uri)` | Blob URL criado a partir dos bytes (`pdf_blob_web.dart`) |
| Web (fallback) | `PdfViewer.data(Uint8List, sourceName)` | apenas se o Blob URL não estiver disponível |

O widget é montado em `lib/features/viewer/presentation/pdf_render_view.dart` com:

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
- O `PdfRenderView` cuida apenas do ciclo de vida/assinatura estrutural, escolha da
  fonte (`uri`/`file`/`data`), tema de seleção e ligação desses colaboradores; os
  estados de carregamento/vazio/erro ficam em `widgets/pdf_viewer_states.dart`.

O zoom é sincronizado pelo listener do próprio controller (é um
`ValueListenable<Matrix4>`): a `PdfEngine` converte a escala absoluta do PDFium
(`currentZoom`) para um nível **relativo** ao enquadramento inicial — 100% = página
ajustada à janela. Assim o rótulo e o limite de 300% não dependem do tamanho da
página ou da janela.

A chave do widget combina a `documentRevision` da engine com a origem do documento
(URL, caminho ou tamanho dos bytes), garantindo que trocar de documento recrie o
viewer e que notificações de página/zoom **não** o recriem.

### Navegação entre páginas

`controller.goToPage` do pdfrx **reduz o zoom** para caber a página inteira. Para
preservar o zoom escolhido, a engine calcula a matriz de destino com
`calcMatrixFor(pageLayout.center, zoom: base * nível)` e chama `controller.goTo`.

### Blob URL na web

Na web o arquivo escolhido vira um `Blob` (`application/pdf`) e um object URL via
`URL.createObjectURL`. A `PdfEngine` guarda apenas a URL, não os bytes. Ao fechar ou
trocar o documento, `URL.revokeObjectURL` é chamado. A implementação fica em
`lib/features/viewer/data/` e usa import condicional (`dart.library.js_interop`),
com um stub vazio nas demais plataformas.

O `pdfrx` empacota o PDFium em WebAssembly (`assets/pdfium.wasm`,
`pdfium_worker.js`). Os assets entram no build web automaticamente; nada precisa ser
adicionado ao `web/index.html`.

### Licença

O `pdfrx` é **MIT** e o PDFium é BSD-3-Clause: não há chave, registro ou aviso de
avaliação. (Antes o projeto usava o Syncfusion, que exigia registrar a Community
License.)

### Limitações relevantes

- As ferramentas visuais (marca-texto, desenho) não são expostas pelo viewer; anotar
  exige uma camada de canvas própria sobre a página.
- Trocar `params` do viewer (por exemplo `textSelectionParams`) recria o estado de
  seleção; por isso a assinatura estrutural inclui `isSelection`.
- O viewer é reconstruído apenas quando o documento/ferramenta muda; o custo de
  notificações foi reduzido com `ListenableBuilder` locais e throttle de zoom
  (ver [Problemas](../Problemas.md)).

## Fluxo resumido

```
file_picker ──> PdfEngine (File | Blob URL | bytes)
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
