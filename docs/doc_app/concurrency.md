[← Voltar ao índice](../README.md)

# Concorrência e Isolates (Interface)

> **Status:** 📝 documenta o estado atual e o plano.

## Estado atual

- **Abertura e renderização:** o seletor/validação (`file_picker` + checagens de
  caminho/bytes) e o carregamento no `PdfEngine` acontecem antes de entrar no leitor
  (ou na troca de documento), com a interface bloqueada por `BlockingWaitOverlay`
  enquanto a operação está pendente. Na web, o Blob URL é criado no carregamento; o
  trabalho pesado de rasterização fica com o PDFium/pdfrx.
- **Histórico:** o `ReadingHistory` atualiza a lista em memória na hora e encadeia as
  gravações no repositório. No desktop, o `sqflite_common_ffi` executa as consultas
  SQLite em um **isolate separado** por padrão; a página é gravada com debounce de
  400 ms (e ao fechar/sair do visualizador). Na web, o repositório em memória não
  toca no disco.
- A `PdfEngine` é um `ChangeNotifier` síncrono: qualquer método (`setTool`,
  `zoomIn`, `onPageChanged`...) altera o estado e chama `notifyListeners()`.
- Os callbacks do viewer (`onViewerReady`, `onPageChanged`) e o listener do
  controller de zoom usam `scheduleMicrotask` (`PdfEngine._notifyLater`) para não
  notificar durante o build/layout do `PdfViewer`.
- **Rebuilds isolados (já aplicado):** a AppBar e o overlay da barra usam
  `ListenableBuilder` próprios; o `PdfRenderView` é `StatefulWidget` e só reconstrói
  o `PdfViewer` quando muda algo estrutural (`isLoading`, `hasDocument`,
  `isSelection`, `documentRevision`, origem do arquivo).
- **Throttle de zoom (já aplicado):** `PdfEngine.onZoomLevelChanged` atualiza o
  estado na hora, mas notifica a UI no máximo a cada 100 ms.
- **`RepaintBoundary` (já aplicado)** em volta do viewer e da barra para evitar
  repinturas cruzadas.

## Plano com isolates

- Leitura de arquivos grandes, extração de texto/metadados, geração de miniaturas
  e pré-renderização de páginas devem rodar em `Isolate.run`/`compute`, enviando
  apenas o necessário (caminho do arquivo ou bytes) e devolvendo resultados prontos.
- Cada documento aberto terá um cancelamento (`CancelToken` lógico) para descartar
  resultados de tarefas antigas ao trocar de arquivo.
- A UI recebe atualizações por mensagens e continua responsiva a 60 FPS+.

> Veja também [Concorrência na Renderização](../doc_render/concurrency.md).
