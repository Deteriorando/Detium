[← Voltar ao índice](../README.md)

# Tratamento de Memória

> **Status:** 📝 documenta o comportamento atual (pdfrx/PDFium, com orçamento de
> cache explícito) e o que ainda precisa ser feito.

## Modelo atual

| Situação | O que fica na memória | Quando é liberado |
|---|---|---|
| Desktop/mobile | `File` (apenas o caminho) + páginas rasterizadas em cache | cache com teto de **64 MB**; tudo ao trocar/fechar o documento e no `dispose` |

- O `PdfViewerParams.maxImageBytesCachedOnMemory` é definido por
  `PdfEngine.imageCacheBudgetBytes` (**64 MB**): ao passar do orçamento, o pdfrx
  descarta as imagens de páginas mais distantes da área visível.
- `PdfEngine.clear()` anula `_pdfFile` e `_archiveName`, incrementa a
  `documentRevision` e reseta página/zoom. Trocar `documentRevision` desmonta o
  `PdfViewer`, que libera o documento PDFium.
- A AppBar do leitor não tem ações de abrir/fechar (apenas o botão de anotações);
  voltar para a Home desmonta a `PdfViewerPage` e o `dispose` da engine libera
  documento e cache.
- `PdfEngine.dispose()` cancela timers, remove o listener do controller e marca a
  engine como descartada (notificações tardias são ignoradas).
- **Linux/glibc:** o runner (`linux/runner/main.cc`) configura
  `M_MMAP_THRESHOLD`/`M_TRIM_THRESHOLD` em **128 KiB** para que buffers grandes
  (imagens rasterizadas, fontes, texto) sejam servidos via `mmap` e devolvidos ao
  SO ao serem liberados; depois que o `PdfViewer` é desmontado,
  `PdfEngine.dispose()` chama `NativeMemoryTrimmer.trim()` (`malloc_trim(0)`)
  para devolver as páginas livres restantes das arenas do alocador. Nas demais
  plataformas o trim é um no-op e vale o alocador do sistema.
- O zoom máximo é **300%** (`PdfEngine.maxZoom`). O custo de um raster cresce com o
  quadrado do zoom, então esse teto é a principal trava contra picos.

## Riscos

- **Teto do orçamento:** o cache é por viewer; abrir dois documentos grandes em
  sequência libera o primeiro apenas quando a `documentRevision` muda.
- **Sem métricas automáticas:** não há coleta de pico por documento; com o modo de
  depuração ativo, o painel de desempenho exibe o RSS (`ProcessInfo.currentRss`).
- **Trim específico de Linux:** `mallopt`/`malloc_trim` só atuam em Linux/glibc;
  Windows e mobile dependem do alocador do sistema (ainda sem medição de ciclos
  abertos/fechados nesses alvos).

## Medições (Linux, build release)

Sonda com `ProcessInfo.currentRss` usando a `PdfEngine` e o `PdfRenderView` reais,
orçamento de cache de 64 MB:

| Documento | Momento | RSS |
|---|---|---:|
| PDF de 25 MB (71 páginas, conteúdo visual pesado) | ao carregar, 100% | ~186 MB |
| mesmo PDF | 225% | ~201 MB |
| mesmo PDF | rolando páginas a 100% | ~270 MB |
| PDF de 1,8 MB (481 páginas) | ao carregar, 100% | ~215 MB |
| mesmo PDF | 225% | ~230 MB |
| mesmo PDF | rolando páginas a 100% | ~257 MB |

Comparação com o renderizador anterior (Syncfusion, mesmo PDF de 25 MB):

| Momento | Syncfusion | pdfrx |
|---|---:|---:|
| carregar a 100% | ~256 MB | ~186 MB |
| 200% | ~776 MB | ~201 MB |
| 250% | ~1.084 MB | ~201 MB |
| rolar até a página 11 a 100% | ~750 MB | ~270 MB |

Conclusões:

- O pico não acompanha só o tamanho do arquivo: **conteúdo visual das páginas e zoom**
  dominam.
- Com orçamento de cache explícito o RSS **para de crescer com o zoom**; sem ele, cada
  nível de zoom somava dezenas de MB (Syncfusion).
- Parte do RSS não volta ao patamar inicial depois de baixar o zoom — é retida pelo
  alocador/PDFium, mas fica limitada pelo orçamento.

### Piso e alavancas (medições adicionais)

O RSS no Linux inclui páginas de bibliotecas compartilhadas (libLLVM do Mesa, GTK,
libicudata). Amostrando `/proc/<pid>/smaps_rollup`:

| Situação | RSS | PSS | Privado |
|---|---:|---:|---:|
| App aberto, sem documento | 152 MB | 75 MB | 47 MB |
| PDF 25 MB, rolagem + zoom 150% (configuração atual) | 257 MB | 181 MB | 152 MB |

Ou seja, ~86 MB do RSS são páginas compartilhadas e reclaimáveis; o app em si custa
~47 MB privados parado. Medições nesta máquina (AMD Vega 8, Mesa radeonsi) — os números
variam com GPU/driver e com o ambiente gráfico.

Alavancas testadas no mesmo cenário (PDF 25 MB, rolar 12 páginas + zoom 150%):

| Configuração | RSS pico | PSS pico |
|---|---:|---:|
| Atual: cache local 64 MB, `extent` 1.0 | 257 MB | 181 MB |
| `PdfImageCacheBudget` de 48 MB (compartilhado) | 243 MB | 167 MB |
| `PdfImageCacheBudget` 24 MB + `extent` 0.75 + cache local 32 MB | 216 MB | 139 MB |

No PDF de 1,8 MB (481 páginas), orçamento compartilhado de 24 MB + `extent` 0.5
baixou o pico de ~257 MB para ~206 MB.

- `maxImageBytesCachedOnMemory` isolado (8, 16, 32, 64 MB) não muda o pico de forma
  significativa: ele limita quantas imagens ficam retidas, não o tamanho de cada uma.
- O `PdfImageCacheBudget` é o único parâmetro que limita a **escala de rasterização**
  (`_boundedRenderingScale`); em troca, o texto fica um pouco mais macio em zoom alto.
- Reduzir `verticalCacheExtent`/`horizontalCacheExtent` tira páginas pré-renderizadas
  fora da tela; em troca, pode piscar página em branco em rolagem rápida.
- `PdfViewerController.releaseCachedImages()` libera as imagens de fato, mas o RSS não
  cai (o alocador e o driver GL retêm as páginas); serve para quando o viewer fica
  oculto (`isVisible: false`), não para reduzir pico.
- O pior caso é o zoom 300%: como o limite por pixels só age quando o raster passa do
  orçamento, o ganho do orçamento compartilhado é maior nesse nível do que nos 150%
  medidos.

### Liberação ao fechar o visualizador (Linux/glibc)

Investigação feita com uma sonda release usando `PdfEngine` e `PdfRenderView` reais
(abrir `test/fixtures/pdftest.pdf`, 481 páginas; aguardar renderizar; avançar duas
páginas; zoom 150%; fechar/descartar; repetir 20 ciclos) e `ProcessInfo.currentRss`
+ `/proc/self/smaps_rollup` + `malloc_stats()`.

#### Sintoma e causa

- O documento **estava** sendo liberado: o `PdfViewer.dispose()` removia listeners,
  liberava as imagens (`releaseAllImages`) e o `PdfDocumentRef` descartava o
  `PdfDocument` (confirmado em teste com `PdfDocumentRef.resolveListenable()`).
  A sonda direta do `pdfrx_engine` (20 ciclos de abrir/renderizar/texto/fechar)
  também estabilizava.
- O que crescia era o **heap nativo do glibc**: imagens rasterizadas/fontes grandes
  eram alocadas e liberadas nas threads do rasterizador e ficavam presas nas arenas
  secundárias do `malloc`. Logo após fechar e rodar `malloc_trim(0)`,
  `malloc_stats()` mostrava arenas com **48 MB, 33 MB e 17 MB** de `system bytes`
  e menos de **0,3 MB** em uso; o RSS ficava ~30–50 MB acima do piso e subia a cada
  ciclo (mesmo com trim manual, ~169 MB no ciclo 1 → ~225 MB no ciclo 20).
- Com `MALLOC_MMAP_THRESHOLD_=131072` no ambiente, o mesmo teste de 20 ciclos já
  estabilizava em ~154–165 MB, confirmando que o problema era o alocador e não um
  vazamento de objetos Dart/pdfrx/PDFium.

#### Correção

1. `linux/runner/main.cc`: `mallopt(M_MMAP_THRESHOLD, 128 * 1024)` e
   `mallopt(M_TRIM_THRESHOLD, 128 * 1024)` antes de iniciar GTK/Flutter, para
   buffers grandes irem direto para `mmap` e retornarem ao SO ao serem liberados.
2. `lib/core/memory/native_memory_trimmer.dart`: chama `malloc_trim(0)` via FFI
   (Linux; no-op nas outras plataformas), acionado por `PdfEngine.dispose()` depois
   do `PdfViewer` já ter sido desmontado (os filhos são descartados antes do pai).

#### Resultado (mesma sonda, 20 ciclos, sem variáveis de ambiente)

| Momento | Antes | Depois |
|---|---:|---:|
| Maior pico ao abrir | ~225–260 MB | ~160–173 MB |
| RSS após fechar (ciclo 1) | ~169–231 MB | ~152–157 MB |
| RSS após fechar (ciclo 20) | ~225–260 MB, ainda subindo | ~160–171 MB, estável |

O patamar pós-fechamento ~157–171 MB fica ~30–35 MB acima do boot (~126 MB) por
caches de engine/Dart/Mesa/fontes aquecidos no primeiro uso; o valor oscila ~10 MB
com a coleta de lixo, mas não cresce por ciclo. O teste unitário
`test/core/native_memory_trimmer_test.dart` cobre o lookup/call de `malloc_trim`.

## Nova arquitetura?

Para manter rolagem contínua, zoom e seleção, o pdfrx com orçamento compartilhado já
fica perto do piso (~110 MB privados contra 47 MB do app vazio). Ir abaixo de ~150 MB
de RSS exigiria:

1. **Viewer próprio de página única** (renderiza a página atual e no máximo uma
   vizinha, raster limitado, descarta o resto): economiza uns 40 MB privados, mas
   perde rolagem contínua, seleção de texto e zoom animado, tudo reimplementado.
2. **Sair do Flutter** (GTK/Qt + MuPDF/Poppler): levaria a 30–60 MB de RSS, ao custo
   da UI multiplataforma.

Decisão atual: **não aplicar nenhuma dessas mudanças por enquanto** — as medições e
opções ficam registradas aqui.

## Plano

1. **Medição contínua:** repetir a sonda em Android e desktop com PDFs de 5, 50 e 200 MB.
2. **Modo leve:** se o custo de nitidez for aceitável, usar `PdfImageCacheBudget` de
   24–32 MB + `extent` 0.5–0.75 apenas para documentos grandes (ex.: mais de 20 MB ou
   200 páginas), preservando a nitidez dos pequenos.
3. **Reabertura:** não manter bytes de arquivos que já não estão visíveis.
4. **Fechar documento:** voltar para a Home ao terminar a leitura; isso descarta a
   página/engine e libera o documento e o cache.
