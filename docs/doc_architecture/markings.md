[← Voltar ao índice](../README.md)

# Sistema de marcações — implementação

> **Status:** ✅ implementado. Explica como o marca-texto livre e o marca-texto
> vinculado às anotações funcionam por dentro, sem acoplar a feature `markings` ao
> leitor.

## Visão geral

O sistema tem dois modos, definidos pelo enum `MarkingMode`:

| Modo | Origem | Persistência |
|---|---|---|
| `MarkingMode.free` | Botão **Marcar seleção** da barra flutuante ou item **Marcar** do menu de contexto | JSON próprio, sem depender de anotação |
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
└── domain/
    ├── marking.dart                       # modelo + enums + toJson/fromJson
    ├── markings_controller.dart           # ChangeNotifier + fila de gravação
    └── markings_repository.dart           # contrato de persistência
```

A feature não tem tela própria: o botão e o item de menu vivem no `viewer`, que
trabalha apenas com a seleção de texto. A composição com o armazenamento fica em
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
  pink(0x66EC4899);
}
```

`JsonMarkingsRepository` grava o `color.name`; valores desconhecidos caem no
amarelo. A cor das novas marcações vem da preferência `viewerHighlightColor` das
configurações do app (convertida para `MarkingColor` no callback `highlightColor`
entregue pelo `lib/app/app.dart`), que
já suporta amarelo, verde, azul e rosa sem migração de dados.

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
- `forDocument(path)` filtra as marcações do documento aberto.
- `forAnnotation(annotationId)` filtra as marcações vinculadas.
- `add(...)` gera o id, normaliza texto/página, atualiza a lista na hora e enfileira
  a gravação.
- `remove(id)` remove uma marcação específica.
- `removeByAnnotationId(annotationId)` remove todas as marcações de uma anotação;
  é usado quando a anotação é excluída pelo painel.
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

Dois caminhos acionam o mesmo callback:

- **Menu de contexto:** `buildPdfSelectionContextMenu` recebe `onMark` e mostra o
  item **Marcar** quando há seleção e o app injetou o callback.
- **Barra flutuante:** o `FloatingToolbar` recebe `onMarkSelection` e desenha o
  botão `Icons.highlight_alt` com tooltip **Marcar seleção** (chave
  `create-free-marking`). O `PdfRenderView` entrega o `PdfSelectionController` ao
  `PdfViewerPage` por `onSelectionControllerCreated`, e o botão usa a seleção atual.

O `PdfViewerPage` descobre caminho/nome do documento e repassa o `SelectionMarkup` ao
app. `AnnotationsMarkingsOrchestrator.freeMarking` converte os spans para `MarkingSpan`, consulta
`MarkingsController.isAlreadyMarked` e:

- se a seleção já estiver marcada, não grava nada e mostra
  **"esta parte do texto já está marcada."**;
- se a seleção não tiver retângulos, mostra
  **"Não foi possível marcar este trecho."**;
- caso contrário, chama `MarkingsController.add` com `MarkingMode.free` sem exibir
  popup de sucesso.

Se não houver seleção, o botão mostra **"Selecione um texto para marcar."**.

#### Verificação de marcação repetida

`isSelectionAlreadyMarked` (em `marking.dart`) compara a seleção com as marcações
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

Quando a seleção tem **exatamente os mesmos caracteres** e a mesma geometria de
uma marcação livre existente, `AnnotationsMarkingsOrchestrator.freeMarking` chama
`MarkingsController.removeMatchingFreeMarking`. A marcação é removida do estado e
do JSON, funcionando como alternância (clicar em **Marcar** sobre o mesmo trecho
liga/desliga o destaque).

`findMatchingMarking` compara os runas sem espaços para exigir igualdade exata dos
caracteres e confere a cobertura geométrica. `removeMatchingFreeMarking` só age
quando `marking.mode == MarkingMode.free`; uma marcação vinculada à anotação
(`MarkingMode.annotation`) retorna `false`, o app mostra o aviso de trecho já
marcado e a marcação permanece. Marcações vinculadas só são removidas por
`AnnotationsMarkingsOrchestrator.removeAnnotation` (botão de lixeira do painel) via
`removeByAnnotationId`.

#### Remoção das áreas já marcadas

Quando a seleção não é uma repetição exata, mas se sobrepõe a marcações existentes
(por exemplo, o usuário marca um trecho já destacado e acrescenta caracteres),
`subtractMarkedAreas` (também em `marking.dart`) subtrai os retângulos já marcados
dos retângulos da seleção, página a página:

- cada retângulo da seleção é dividido em até quatro faixas disjuntas (esquerda,
  direita, baixo e cima) ao remover a interseção com cada retângulo existente;
- retângulos residuais menores que 0,5 ponto do PDF são descartados para evitar
  fatias de arredondamento;
- o resultado são apenas os "quadrados" ainda não marcados;
- se nada sobrar, o app trata como trecho já marcado e mostra o popup sem gravar.

`MarkingsController.unmarkedSpans` aplica a subtração somente com as marcações do
documento atual. `AnnotationsMarkingsOrchestrator.freeMarking` e
`AnnotationsMarkingsOrchestrator.annotateSelection` passam a salvar em `MarkingSpan`
apenas essas áreas restantes, de modo que a mesma região nunca é pintada duas vezes
e o destaque não fica mais escuro a cada marcação.

### 3. Marcação vinculada à anotação

Ao salvar uma anotação, `AnnotationsMarkingsOrchestrator.annotateSelection`:

1. abre o `AnnotationNameDialog` com o texto e a página do `SelectionMarkup`;
2. chama `AnnotationsController.add` e recebe a anotação criada;
3. subtrai as áreas já marcadas e, se restar algum quadrado novo, chama
   `MarkingsController.add` com `MarkingMode.annotation`, `annotationId:
   annotation.id` e a geometria restante. Se tudo já estiver marcado, mantém a
   marcação existente sem duplicar.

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
`AnnotationsMarkingsOrchestrator.buildMarkingOverlay`. O
`PdfRenderView` registra um `pagePaintCallbacks` que, para cada página visível:

1. pergunta ao builder as marcações do documento;
2. filtra os spans daquela página;
3. converte cada `PdfRect` com
   `toRect(page: page, scaledPageSize: pageRect.size)` e desloca por
   `pageRect.topLeft`;
4. pinta com a cor ARGB da marcação.

Como o callback é recalculado a cada pintura, o desenho acompanha zoom, scroll e
relayout sem armazenar a marcação na memória do renderizador.

Quando uma marcação é criada ou removida, o `MarkingsController` notifica o
`Listenable` passado ao `PdfRenderView`, que reconstrói o `PdfViewer` com os novos
parâmetros de pintura.

## Composição no app

`DetiumApp` cria (ou recebe em testes) um `MarkingsController`, chama `load()` sem
bloquear a UI e libera no `dispose` quando é dono do controller. O
`AnnotationsMarkingsOrchestrator` coordena o controller e o
`AppPagesController` injeta no `PdfViewerPage`:

- `markingsListenable: orchestrator.markings`;
- `markingsOverlayBuilder: orchestrator.buildMarkingOverlay`;
- `onFreeMarking: orchestrator.freeMarking`.

O leitor continua conhecendo apenas `Listenable`, `MarkingOverlayBuilder`,
`SelectionMarkup` e callbacks — sem importar `Marking`, repositório ou controller.

## Testes

| Arquivo | Cobertura |
|---|---|
| `test/markings_controller_test.dart` | Serialização do modelo, enums, retângulos inválidos, ordenação, filtros por documento/anotação, remoção vinculada, persistência JSON, criação durante a carga, verificação caractere a caractere/geométrica de marcação repetida, subtração das áreas já marcadas e alternância/remoção apenas de marcação livre |
| `test/json_markings_repository_test.dart` | Caminho `markings/markings.json`, conteúdo versionado, persistência entre instâncias, tolerância a itens/arquivo inválidos |
| `test/widget_test.dart` | Botão **Marcar seleção** da barra flutuante |
| `test/annotations_widget_test.dart` | Painel delegando a remoção ao callback do app (usado para remover marcações vinculadas) |
| `test/annotations_markings_orchestrator_test.dart` | Criação de anotação com marcação vinculada, remoção em cascata e alternância de marcação livre |
| `test/pdf_selection_controller_test.dart` | `selectedMarkup()` seguro sem documento |

## Como estender

- **Escolher cores:** o seletor já existe na tela **Configurações do
  visualizador** e é aplicado no callback `highlightColor` do
  `AnnotationsMarkingsOrchestrator` ao chamar `MarkingsController.add`. Novas cores
  podem ser adicionadas aos dois enums mantendo os mesmos nomes.
- **Remover/editar marcação:** crie uma lista de marcações ou um menu sobre o
  retângulo e use `MarkingsController.remove(id)`. O `Listenable` já repinta o PDF.
- **Desenho livre/borracha:** o contrato `MarkingOverlaySpan` pode ser estendido com
  outros tipos de geometria, mantendo o `viewer` desacoplado do armazenamento.
- **Novo armazenamento:** implemente `MarkingsRepository` e ajuste
  `createMarkingsRepository`; o controller e a pintura não mudam.

## Limitações atuais

- Sem borracha e sem edição de marcações existentes (a cor é definida nas configurações).
- A marcação cobre o texto selecionado; não há edição do trecho ou da geometria.
- PDFs escaneados sem camada de texto não geram marcação de texto.
- A geometria usa as coordenadas do PDF; mudanças de rotação da página não são
  recalculadas em versões antigas do arquivo.

## Veja também

- [Marcações de texto — comportamento e dados](../doc_app/ux_markings.md)
- [Anotações de texto — implementação](annotations.md)
- [Visualizador PDF & Ferramentas](../doc_app/ux_viewer.md)
- [Arquitetura Feature-first](feature_first.md)
