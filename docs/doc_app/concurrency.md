[← Voltar ao índice](../README.md)

# Concorrência e Isolates (Interface)

> **Status:** 📝 documenta o estado atual e o plano.

## Estado atual

- **Tudo roda na UI thread.** Abrir o arquivo (`file_picker`), guardar bytes e
  repassar ao `SfPdfViewer` acontecem no mesmo isolate que desenha a interface.
- A `PdfEngine` é um `ChangeNotifier` síncrono: qualquer método (`setTool`,
  `zoomIn`, `onPageChanged`...) altera o estado e chama `notifyListeners()`.
- Os callbacks do viewer (`onDocumentLoaded`, `onPageChanged`,
  `onZoomLevelChanged`) usam `scheduleMicrotask` (`PdfEngine._notifyLater`) para
  não notificar durante o build/layout do `SfPdfViewer`.
- A `PdfViewerPage` depende do `PdfEngineProvider` no topo da árvore, então **toda**
  notificação reconstrói AppBar, viewer e barra flutuante. Durante o pinch-zoom o
  callback de zoom dispara repetidamente — é o principal ponto de jank conhecido
  (ver [Problemas](../Problemas.md)).

## Melhorias planejadas (sem isolates)

1. **Isolar rebuilds:** `ListenableBuilder`/`AnimatedBuilder` apenas na AppBar e na
   barra; `PdfRenderView` só reconstrói quando muda algo estrutural
   (`hasDocument`, `isLoading`, `isSelection`, arquivo).
2. **Throttle do rótulo de zoom:** limitar a atualização visual do percentual a
   ~100 ms durante gestos contínuos.
3. **`RepaintBoundary`** entre viewer e barra para evitar repinturas cruzadas.

## Plano com isolates

- Leitura de arquivos grandes, extração de texto/metadados, geração de miniaturas
  e pré-renderização de páginas devem rodar em `Isolate.run`/`compute`, enviando
  apenas o necessário (caminho do arquivo ou bytes) e devolvendo resultados prontos.
- Cada documento aberto terá um cancelamento (`CancelToken` lógico) para descartar
  resultados de tarefas antigas ao trocar de arquivo.
- A UI recebe atualizações por mensagens e continua responsiva a 60 FPS+.

> Veja também [Concorrência na Renderização](../doc_render/concurrency.md).
