[← Voltar ao índice](../README.md)

# Sistema de marcações — implementação

> **Status:** ✅ implementado. Explica como o marca-texto livre e o marca-texto
> vinculado às anotações funcionam por dentro, sem acoplar a feature `markings` ao
> leitor.

## Visão geral

O sistema tem dois modos, definidos pelo enum `MarkingMode`:

| Modo | Origem | Persistência |
|---|---|---|
| `MarkingMode.free` | Item **Marcar** do menu de contexto | JSON próprio, sem depender de anotação |
| `MarkingMode.annotation` | Criado automaticamente quando uma anotação de texto é salva | JSON próprio, com `annotationId` apontando para a anotação |

A marcação guarda a **geometria da seleção em coordenadas da página PDF**. Assim o
retângulo continua alinhado ao texto em qualquer zoom e pode ser repintado quando o
documento é reaberto.

## Estrutura da feature

```text
lib/features/markings/
├── data/
│   ├── json_markings_repository.dart      # <suporte>/markings/markings.json
│   └── markings_repository_factory.dart   # devolve JsonMarkingsRepository
├── domain/
│   ├── marking.dart                       # modelo + enums + toJson/fromJson
│   ├── marking_comparison.dart            # trecho repetido ou tocado
│   ├── marking_coordinator.dart           # conversão, cor exibida e destaques
│   ├── marking_entry.dart                 # registro persistido, mesmo inválido
│   ├── marking_geometry.dart              # subtração de áreas
│   ├── marking_overlay.dart               # contrato de pintura
│   ├── markings_controller.dart           # ChangeNotifier + fila de gravação
│   └── markings_repository.dart           # contrato de persistência
└── presentation/widgets/                  # painel, card e diálogos
```

O item de menu vive no `viewer`, que trabalha apenas com a seleção de texto. A
composição com o armazenamento fica em
`lib/app/controllers/annotations_markings_orchestrator.dart` (criado pelo
`lib/app/app.dart`), seguindo o mesmo padrão das anotações.

Não existe repositório de marcações em memória no código de produção. O app usa
somente `JsonMarkingsRepository`; os testes de controller usam um repositório falso
local ao arquivo de teste ou um diretório temporário real.

## Domínio

### `MarkingMode`

```dart
enum MarkingMode { free, annotation }
```

O valor é gravado no JSON pelo nome (`"free"`/`"annotation"`). Um valor desconhecido
lança `FormatException`, e o repositório ignora apenas o registro inválido.

### `MarkingColor`

```dart
enum MarkingColor {
  yellow(0x66FFEB3B),
  green(0x6634A853),
  blue(0x663B82F6),
  pink(0x66EC4899),
  red(0x66EF4444),
  gray(0x666B7280),
  cyan(0x6606B6D4);
}
```

`JsonMarkingsRepository` grava o `color.name`; valores desconhecidos caem no
amarelo. A cor das novas marcações vem da preferência `viewerHighlightColor` das
configurações do app (convertida para `MarkingColor` no callback `highlightColor`
entregue pelo `lib/app/app.dart`), que
já suporta amarelo, verde, azul, rosa, vermelho, cinza e ciano sem migração de
dados.

### `MarkingRect` e `MarkingSpan`

- `MarkingRect` guarda `left`, `top`, `right` e `bottom` em coordenadas do PDF.
  Segue a convenção do `pdfrx`: `top` é maior que `bottom` e a origem fica no canto
  inferior esquerdo da página. Retângulos sem área são descartados.
- `MarkingSpan` agrupa os retângulos de uma página (`page` 1-based). Uma seleção que
  atravessa páginas gera vários spans.

### `Marking`

Campos persistidos:

| Campo | Significado |
|---|---|
| `id` | Identificador único gerado na criação |
| `documentPath` | Caminho local do PDF |
| `documentName` | Nome exibido do documento |
| `mode` | `free` ou `annotation` |
| `annotationId` | Presente apenas no modo `annotation` |
| `text` | Texto selecionado no momento da marcação |
| `page` | Página principal (primeiro span) |
| `color` | Nome da cor (`yellow` por padrão) |
| `spans` | Geometria por página, com os retângulos |
| `createdAt` | Data/hora ISO 8601 da criação |

`Marking.fromJson` valida tipos e campos obrigatórios. Spans ou retângulos inválidos
são ignorados individualmente para não perder a marcação inteira.

## Persistência

`JsonMarkingsRepository` grava em:

```text
<getApplicationSupportDirectory()>/markings/markings.json
```

Formato:

```json
{
  "version": 1,
  "markings": [
    {
      "id": "1766155800000000-0",
      "documentPath": "/caminho/livro.pdf",
      "documentName": "livro.pdf",
      "mode": "free",
      "text": "Trecho selecionado",
      "page": 3,
      "color": "yellow",
      "spans": [
        {
          "page": 3,
          "rects": [
            { "left": 72.0, "top": 640.5, "right": 410.2, "bottom": 628.0 }
          ]
        }
      ],
      "createdAt": "2026-12-19T14:30:00.000"
    }
  ]
}
```

- A pasta é criada recursivamente na primeira gravação.
- `saveAll` usa `JsonEncoder.withIndent('  ')` e grava de forma atômica
  (`core/storage/atomic_file.dart`: arquivo `.tmp` + `rename`), preservando o JSON
  anterior se a escrita falhar.
- `loadAll` aceita o objeto com `markings` ou uma lista raiz, ignora itens inválidos
  e devolve lista vazia para arquivo ausente, vazio ou JSON corrompido.

## `MarkingsController`

`ChangeNotifier` com a mesma semântica do controller de anotações:

- `load()` lê uma única vez e mescla o que já estava em memória, evitando perder
  marcações criadas enquanto o arquivo era lido.
- `forDocument(path)` e `entriesForDocument(path)` filtram o documento aberto
  comparando o caminho normalizado (`normalizeFilePath`); o mesmo critério vale
  para `removeForDocument` e `takeOverFreeAreas`, e novas marcações reaproveitam
  o caminho salvo do mesmo documento.
- `forAnnotation(annotationId)` filtra as marcações vinculadas.
- `add(...)` gera o id, normaliza texto/página, atualiza a lista na hora e enfileira
  a gravação.
- `remove(id)` remove uma marcação específica.
- `removeByAnnotationId(annotationId)` remove todas as marcações de uma anotação;
  é usado quando a anotação é excluída pelo painel.
- `removeForDocument(path)` remove as marcações livres e os registros inválidos,
  preservando os destaques de anotações.
- `takeOverFreeAreas(linked)` recorta das marcações livres a área de uma marcação
  de anotação.
- `_enqueue` encadeia as escritas para não gravar o mesmo arquivo em paralelo.
- `flush()` aguarda as gravações pendentes (testes) e `close()` fecha o repositório.

## Integração com o leitor

### 1. Seleção com geometria

`PdfSelectionController.selectedMarkup()` usa
`delegate.getSelectedTextRanges()` e, para cada range, percorre
`enumerateFragmentBoundingRects()` para obter os retângulos em coordenadas do PDF.
O resultado é um `SelectionMarkup`:

```dart
class SelectionMarkup {
  final String text;
  final List<SelectionSpan> spans;
  int get page => spans.isEmpty ? 1 : spans.first.page;
}
```

O texto antigo (`selectedText()`) continua disponível para cópia e compatibilidade.

### 2. Marcação livre

O item **Marcar** (`onMark` em `buildPdfSelectionContextMenu`) aciona
`onConventionalMarking`. Com **Escolher cor antes de marcar** ligada, o
`PdfRenderView` passa um `pickColor`, que só é chamado quando há algo novo a
salvar. O `PdfViewerPage` descobre caminho/nome do documento e repassa o
`SelectionMarkup` a `AnnotationsMarkingsOrchestrator.conventionalMarking`, que
segue esta ordem:

1. seleção sem retângulos: mostra **"Não foi possível marcar este trecho."**;
2. mesmo trecho de uma marcação livre: remove
   (`removeMatchingFreeMarking`);
3. trecho todo coberto: remove inteiras as marcações livres tocadas pela seleção
   (`selectionTouchesMarking`); se só houver anotações, mostra **"esta parte do
   texto já está marcada."**;
4. caso contrário: pede a cor (se houver `pickColor`) e salva apenas as áreas
   novas com `MarkingMode.free`.

`freeMarking` segue as mesmas regras, sempre com a cor padrão.

#### Verificação de marcação repetida

`isSelectionAlreadyMarked` (em `marking_comparison.dart`) compara a seleção com as marcações
do mesmo documento em duas etapas:

1. **Caractere a caractere:** o texto selecionado e o texto de cada marcação são
   reduzidos removendo espaços/quebras de linha; os runas (pontos de código Unicode)
   da seleção precisam ser iguais ou um trecho contíguo dos caracteres da marcação.
   Uma alteração de acento, letra ou ordem invalida a correspondência.
2. **Geometria:** todos os retângulos da seleção precisam estar contidos nos
   retângulos da marcação, na mesma página (tolerância de 1 ponto do PDF). Assim, a
   mesma palavra em outro lugar da página ainda pode ser marcada.

`MarkingsController.isAlreadyMarked` aplica a verificação apenas às marcações do
documento informado; quando ela detecta um trecho já coberto, o app mostra
**"esta parte do texto já está marcada."**.

#### Alternância da marcação livre (remover ao marcar de novo)

`findMatchingMarking` compara os runas sem espaços para exigir igualdade exata dos
caracteres e confere a cobertura geométrica. `removeMatchingFreeMarking` só age
quando `marking.mode == MarkingMode.free`. Marcações vinculadas só são removidas
junto com a anotação, via `removeByAnnotationId`.

`selectionTouchesMarking` exige a mesma página, alguma largura em comum e mais da
metade da altura da linha, para não atingir a linha vizinha.

#### Remoção das áreas já marcadas

Quando a seleção se sobrepõe a marcações existentes e traz texto novo,
`subtractMarkedAreas` (em `marking_geometry.dart`) subtrai os retângulos já
marcados dos retângulos da seleção, página a página:

- cada retângulo da seleção é dividido em até quatro faixas disjuntas (esquerda,
  direita, baixo e cima) ao remover a interseção com cada retângulo existente;
- retângulos residuais menores que 0,5 ponto do PDF são descartados para evitar
  fatias de arredondamento;
- o resultado são apenas os "quadrados" ainda não marcados.

Na marcação livre, a subtração considera todas as marcações do documento
(`MarkingsController.unmarkedSpans`). Na anotação, considera só as de outras
anotações.

### 3. Marcação vinculada à anotação

Ao salvar uma anotação, `AnnotationsMarkingsOrchestrator.annotateSelection`:

1. abre o `AnnotationNameDialog` com o texto e a página do `SelectionMarkup`;
2. chama `AnnotationsController.add` e recebe a anotação criada;
3. subtrai apenas as áreas de outras anotações e, se restar algo, salva a
   marcação com `MarkingMode.annotation` e `annotationId`;
4. chama `takeOverFreeAreas`, que remove ou recorta as marcações livres cobertas.

Quando a anotação é removida pelo painel,
`AnnotationsMarkingsOrchestrator.removeAnnotation` remove a anotação e chama
`removeByAnnotationId`, evitando marcações órfãs.

### 4. Pintura sobre o PDF

O `viewer` não importa a feature `markings`. Ele expõe contratos genéricos:

```dart
class MarkingOverlaySpan {
  final int page;
  final List<PdfRect> rects;
  final int colorArgb;
}

typedef MarkingOverlayBuilder =
    List<MarkingOverlaySpan> Function(String documentPath);
```

O app converte as marcações persistidas com
`AnnotationsMarkingsOrchestrator.buildMarkingOverlay`, que delega ao
`MarkingCoordinator`. A cor das marcações livres segue `sharedFreeColor`: a cor
padrão quando **Escolher cor antes de marcar** está desligada, ou a cor salva de
cada uma quando está ligada. O
`PdfRenderView` registra um `pagePaintCallbacks` que, para cada página visível:

1. pergunta ao builder as marcações do documento;
2. filtra os spans daquela página;
3. converte cada `PdfRect` com
   `toRect(page: page, scaledPageSize: pageRect.size)` e desloca por
   `pageRect.topLeft`;
4. pinta com a cor ARGB do destaque.

Como o callback é recalculado a cada pintura, o desenho acompanha zoom, scroll e
relayout sem armazenar a marcação na memória do renderizador. Depois das
marcações, o mesmo viewer pinta os traços da feature separada `drawing`
(`buildDrawingPaintCallback`), de modo que o desenho fique por cima do
marca-texto.

Quando mudam as marcações ou as configurações, `markingsAppearance`
(`Listenable.merge` dos dois controllers) avisa o `PdfRenderView`, que reconstrói o
`PdfViewer` com os novos parâmetros de pintura.

### 5. Ir até a marcação ou anotação

O clique em um card de marcação ou de anotação passa pelo mesmo caminho no
`AnnotationsMarkingsOrchestrator`: ele resolve o destino e envia página + primeiro
retângulo via `PdfNavigationCallback`. Para uma anotação, usa a marcação vinculada
(`markings.forAnnotation`); sem marcação vinculada ou geometria, envia a página
salva. No leitor, `_navigateTo` fecha o painel e chama `PdfEngine.goToArea` com o
primeiro retângulo; o zoom é mantido e, se a linha for mais larga que a tela, o
começo do trecho continua visível. Sem retângulos, usa `goToPage`.

## Composição no app

`DetiumApp` cria (ou recebe em testes) um `MarkingsController`, chama `load()` sem
bloquear a UI e libera no `dispose` quando é dono do controller. O
`AnnotationsMarkingsOrchestrator` coordena o controller e o
`AppPagesController` injeta no `PdfViewerPage`:

- `markingsListenable: orchestrator.markingsAppearance`;
- `markingsOverlayBuilder: orchestrator.buildMarkingOverlay`;
- `onFreeMarking: orchestrator.freeMarking`;
- `onConventionalMarking: orchestrator.conventionalMarking`;
- `markingsManagementPanelBuilder: orchestrator.buildMarkingsManagementPanel`.

O leitor continua conhecendo apenas `Listenable`, `MarkingOverlayBuilder`,
`SelectionMarkup` e callbacks — sem importar `Marking`, repositório ou controller.

## Testes

| Arquivo | Cobertura |
|---|---|
| `test/features/markings/markings_controller_test.dart` | Modelo, filtros, persistência, trecho repetido, subtração de áreas e remoção |
| `test/features/markings/json_markings_repository_test.dart` | Caminho, conteúdo versionado e tolerância a arquivo inválido |
| `test/features/markings/markings_management_panel_test.dart` | Clique no card, lixeira e ponto de foco ao navegar |
| `test/app/annotations_markings_orchestrator_test.dart` | Marcação vinculada, anotação assumindo trecho livre, remoção sem pedir cor, sincronização de cores e navegação compartilhada de marcações/anotações ao trecho ou página |
| `test/app/clear_annotations_and_markings_test.dart` | **Limpar todas** nas marcações e nas anotações |

## Como estender

- **Novas cores:** adicione aos dois enums (`ViewerHighlightColor` e
  `MarkingColor`) mantendo os mesmos nomes.
- **Editar marcação:** a lista já permite localizar e remover; uma edição de cor
  pode partir do card e do `MarkingsController`.
- **Desenho livre/borracha:** já vive na feature separada `drawing` e é pintado por
  `pagePaintCallbacks` depois das marcações; `MarkingOverlaySpan` continua dedicado
  ao marca-texto.
- **Novo armazenamento:** implemente `MarkingsRepository` e ajuste
  `createMarkingsRepository`; o controller e a pintura não mudam.

## Limitações atuais

- Sem borracha e sem edição de marcações existentes (a borracha existente é do
  desenho livre, em `features/drawing`).
- A marcação cobre o texto selecionado; não há edição do trecho ou da geometria.
- PDFs escaneados sem camada de texto não geram marcação de texto.
- A geometria usa as coordenadas do PDF; mudanças de rotação da página não são
  recalculadas em versões antigas do arquivo.

## Veja também

- [Marcações de texto — comportamento e dados](../doc_app/ux_markings.md)
- [Anotações de texto — implementação](annotations.md)
- [Visualizador PDF & Ferramentas](../doc_app/ux_viewer.md)
- [Arquitetura Feature-first](feature_first.md)
