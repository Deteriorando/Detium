[← Voltar ao índice](../README.md)

# Sistema de anotações — implementação

> **Status:** ✅ implementado. Explica como a feature `annotations` foi feita e como
> ela se conecta ao leitor sem misturar regras de seleção com persistência.

## Estrutura da feature

```text
lib/features/annotations/
├── data/
│   ├── annotations_repository_factory.dart  # devolve JsonAnnotationsRepository
│   ├── json_annotations_repository.dart     # <suporte>/annotations/annotations.json
│   └── in_memory_annotations_repository.dart # usado em testes
├── domain/
│   ├── annotation.dart                      # modelo + toJson/fromJson
│   ├── annotations_controller.dart          # ChangeNotifier + fila de gravação
│   └── annotations_repository.dart          # contrato de persistência
└── presentation/
    └── widgets/                             # todas as interfaces da feature
        ├── annotation_card.dart
        ├── annotation_name_dialog.dart
        └── annotations_panel.dart
```

A feature não importa o leitor. A composição fica em `lib/app/app.dart`, que cria o
`AnnotationsController` e o `AnnotationsMarkingsOrchestrator`
(`lib/app/controllers/annotations_markings_orchestrator.dart`), e o
`AppPagesController` entrega ao `PdfViewerPage` um construtor de painel
(`AnnotationsPanelBuilder`) e um callback de criação (`AnnotateSelectionCallback`).
Assim o leitor só conhece contratos genéricos e a feature-first continua valendo:
`viewer` não importa a `presentation` de `annotations`.

Ao salvar uma anotação, o app também cria uma marcação vinculada na feature
`markings` (`MarkingMode.annotation`, com `annotationId`). A anotação continua sendo
o registro nomeado do painel; a marcação é o destaque visual no PDF. Detalhes em
[Sistema de marcações — implementação](markings.md).

## Domínio

### `Annotation`

Modelo imutável com `id`, `documentPath`, `documentName`, `name`, `description`,
`color`, `text`, `page` e `createdAt`. `toJson` grava a data em ISO 8601; `fromJson`
valida tipos e campos obrigatórios e lança `FormatException` em registros inválidos.
Página menor que 1 é normalizada para 1. `description` e `color` são opcionais na
leitura para manter compatibilidade com arquivos antigos (vazio e amarelo).

### `AnnotationsRepository`

Contrato com três operações assíncronas:

```dart
abstract interface class AnnotationsRepository {
  Future<List<Annotation>> loadAll();
  Future<void> saveAll(List<Annotation> annotations);
  Future<void> close();
}
```

### `AnnotationsController`

`ChangeNotifier` responsável pelo estado em memória:

- `load()` lê o repositório uma única vez (guarda `_loadFuture`), mescla o que já
  estava em memória com o carregado (evita perder anotações criadas durante a
  leitura) e ordena por `createdAt` decrescente.
- `forDocument(documentPath)` filtra a lista para o painel do documento atual
  comparando o caminho normalizado (`normalizeFilePath`); ao criar uma nova
  anotação para um documento já registrado, o caminho salvo existente é
  reaproveitado para manter a mesma identidade entre as seções da Home.
- `add(...)` gera o id com `microsecondsSinceEpoch` + contador, normaliza título,
  descrição e texto, aplica a cor e a página, atualiza a lista na hora e enfileira a
  gravação. Se o carregamento inicial ainda não terminou, espera por ele antes de
  gravar para não sobrescrever o arquivo com uma lista parcial.
- `update(id, name:, description:, color:)` substitui os campos editáveis mantendo
  id, documento, texto, página e data de criação; notifica e persiste.
- `remove(id)` remove da memória, notifica o painel e persiste a lista atualizada
  em seguida.
- `_enqueue` encadeia as escritas em `_writes`, evitando gravações simultâneas no
  mesmo arquivo. Erros de disco são registrados com `debugPrint` sem quebrar a UI.
- `flush()` aguarda as gravações pendentes (útil em testes) e `close()` aguarda e
  fecha o repositório no `dispose`.

### Persistência JSON

`JsonAnnotationsRepository` (usado no desktop/mobile) resolve o arquivo em
`<getApplicationSupportDirectory()>/annotations/annotations.json`. A pasta é criada
recursivamente na primeira gravação e o conteúdo é:

```json
{
  "version": 1,
  "annotations": [ /* Annotation.toJson() */ ]
}
```

- `saveAll` serializa com `JsonEncoder.withIndent('  ')` e grava de forma atômica
  (`core/storage/atomic_file.dart`: arquivo `.tmp` + `rename`), preservando o JSON
  anterior se a escrita falhar.
- `loadAll` aceita o objeto com `annotations` e também uma lista raiz. Itens
  inválidos são ignorados individualmente; arquivo ausente, vazio ou JSON
  corrompido retorna lista vazia e registra o motivo no log.
- `InMemoryAnnotationsRepository` implementa o mesmo contrato para testes (sem
  tocar no disco).
- `annotations_repository_factory.dart` devolve diretamente o
  `JsonAnnotationsRepository`, que usa `dart:io` e `path_provider` para resolver o
  diretório de suporte do app.

## Fluxo no código

### 1. Composição no app

`DetiumApp` aceita `annotations` injetável (testes) e, em produção, cria
`AnnotationsController(repository: createAnnotationsRepository())`, chama `load()`
sem bloquear a UI e libera no `dispose` quando é dono do controller.

O `AppPagesController` empurra `PdfViewerPage` (tanto em `openPdf` quanto em
`openRecent`) passando callbacks do `AnnotationsMarkingsOrchestrator`:

- `annotationsPanelBuilder: buildAnnotationsPanel` → monta `AnnotationsPanel`
  com o controller, o `documentPath` atual, a opacidade/desfoque configurados e o
  callback compartilhado `PdfNavigationCallback`, que resolve a marcação vinculada
  e foca o trecho (ou cai na página salva);
- `onAnnotateSelection: annotateSelection` → abre `AnnotationNameDialog` com
  título, descrição e cor, chama `annotations.add(...)` e mostra o card flutuante
  "Anotação salva.";
- `onEdit` do painel → `updateAnnotation`, que chama `annotations.update(...)` e,
  quando a cor muda, `markings.updateColorForAnnotation(...)` para repintar a
  marcação vinculada;
- `onRemove` do painel → `removeAnnotation`, que remove a anotação e as marcações
  vinculadas.

### 2. Botão de lápis e painel lateral direito

`PdfViewerPage` mantém um `ValueNotifier<bool> _isAnnotationsOpen` e configura:

- **AppBar:** `ViewerAppBar` recebe o `ValueNotifier` e desenha o `IconButton` com
  `Icons.edit`, tooltip **Anotações**, chave `toggle-annotations`, `isSelected`
  destacando o estado ativo e um callback que alterna o valor (`_toggleAnnotations`).
- **Painel:** dentro do `Scaffold.body` há um `Stack`; como última camada, um
  `Positioned(top: 0, right: 0, bottom: 0)` com largura de 360 px aparece somente
  quando `_isAnnotationsOpen` é `true`. Assim o painel fica **abaixo da AppBar**
  (o `body` começa abaixo dela) e sobrepõe o viewer/barra flutuante sem deslocar a
  página. Um `ListenableBuilder` na engine recalcula o documento atual a cada
  troca/abertura e chama o builder do app.

O `documentPath` atual é o caminho de `engine.pdfFile`; sem documento local não
há `documentPath` nem criação de anotação. O callback de navegação
`PdfViewerPage._navigateTo(page, [area])` fecha os painéis e chama
`PdfEngine.goToArea(page, area)` quando há área ou `PdfEngine.goToPage(page)` como
fallback. O `AnnotationsMarkingsOrchestrator` centraliza a resolução para marcações
e anotações: nas anotações, busca a marcação vinculada com `forAnnotation` e usa sua
geometria; sem marcação vinculada ou geometria, usa `annotation.page`.

### 3. Navegação para o trecho salvo

`PdfNavigationCallback` recebe a página e uma `PdfRect` opcional. Com área,
`PdfEngine.goToArea(page, area)` foca o começo do trecho mantendo o zoom; sem área,
`PdfEngine.goToPage(int page)` ignora chamadas sem documento, limita a página entre
1 e `pageCount` e delega a `_goToPage`, que:

- atualiza `_pageNumber` imediatamente (mesmo antes do renderizador ficar pronto,
  importante para testes e feedback);
- quando o `PdfViewerController` está pronto, calcula a matriz preservando o zoom
  relativo (`_baseZoom * _zoomLevel`) e anima `goTo` em 150 ms.

O `onPageChanged` do viewer continua sincronizando a página e o histórico de leitura.
O card em si é um `InkWell` que chama `onOpenAnnotation(annotation)`; o painel
repassa a anotação ao orquestrador, que encontra a marcação vinculada e chama o
callback compartilhado com a página e o primeiro retângulo (sem marcação vinculada
ou geometria, envia apenas `annotation.page`). O botão de lixeira no card
(`remove-annotation-<id>`) chama `controller.remove(annotation.id)` sem acionar o
`onTap` do card; o controller remove o item da lista, notifica os listeners (o painel
some com o card na hora) e enfileira a regravação do JSON.

### 4. Criação a partir da seleção de texto

- `PdfSelectionController.selectedMarkup()` lê
  `delegate.getSelectedTextRanges()` e devolve `SelectionMarkup` com o texto e os
  retângulos de cada página (usados também pelas marcações).
- `buildPdfSelectionContextMenu` ganhou os parâmetros opcionais `onAnnotate` e
  `onMark`; quando informados e há texto selecionado, inclui **Anotar** e **Marcar**
  (tipo custom com `label`). Cada item chama `dismissContextMenu()` e o callback.
- `PdfRenderView` recebe `onAnnotateSelection` opcional; ao acionar o item, obtém o
  `SelectionMarkup` pelo controller de seleção e repassa ao `PdfViewerPage`.
- `PdfViewerPage._handleAnnotateSelection` descobre caminho/nome atuais e chama o
  callback do app. O app abre o `AnnotationNameDialog`, que valida título não vazio
  (máximo 80 caracteres), aceita descrição, cor e mostra prévia do trecho e página,
  devolvendo um `AnnotationDraft`. O mesmo diálogo, em modo edição, é aberto pelo
  ícone de lápis do card.
- Depois de salvar a anotação,
  `AnnotationsMarkingsOrchestrator.annotateSelection` desconta só as áreas de
  outras anotações, cria a marcação `MarkingMode.annotation` e chama
  `takeOverFreeAreas` para recortar as marcações livres. A remoção da anotação
  remove as marcações vinculadas.
- `ClearAnnotationsButton`, usado nos painéis desktop e mobile, pede confirmação e
  remove as anotações do documento uma a uma pelo mesmo `onRemove` dos cards.

## Testes

| Arquivo | Cobertura |
|---|---|
| `test/features/annotations/annotations_controller_test.dart` | Modelo/JSON inválido e legado, carga, normalização, ordenação, filtro por documento, atualização, remoção, persistência e criação durante carga |
| `test/features/annotations/json_annotations_repository_test.dart` | Caminho `annotations/annotations.json`, conteúdo versionado, persistência entre instâncias, tolerância a itens/arquivo inválidos |
| `test/features/annotations/annotations_widget_test.dart` | Card (toque e lixeira sem abrir), painel (filtro, remoção persistida, vazio, toque), diálogo (validação e retorno), lápis ativando/desativando a camada abaixo da AppBar e injeção via `DetiumApp` |
| `test/app/annotations_markings_orchestrator_test.dart` | Criação de anotação com marcação vinculada, remoção em cascata, alternância de marcação livre e navegação compartilhada ao trecho/página |
| `test/features/viewer/pdf_engine_test.dart` | `goToPage` com documento, limites e segurança sem documento |
| `test/features/viewer/pdf_selection_controller_test.dart` | `selectedText()` sem documento retorna `null` |

## Como estender

- **Editar pelo painel:** o `AnnotationCard` já expõe o botão de lápis e o
  `AnnotationsList` abre o diálogo de edição; o app sincroniza a cor com as
  marcações vinculadas via `updateAnnotation`.
- **Outras plataformas/armazenamento:** o JSON local já atende desktop e mobile;
  um armazenamento alternativo deve implementar `AnnotationsRepository` e ser
  ligado em `createAnnotationsRepository`. O controller e a UI não mudam.
- **Outros tipos de anotação (marca-texto/desenho):** adicione campos ou um tipo
  selado em `Annotation` com migração de `version` no repositório, mantendo o
  painel desacoplado do formato.

## Veja também

- [Anotações de texto — comportamento e dados](../doc_app/ux_annotations.md)
- [Visualizador PDF & Ferramentas](../doc_app/ux_viewer.md)
- [Arquitetura Feature-first](feature_first.md)
- [Guia de desenvolvimento](../dev/setup.md)
