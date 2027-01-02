[← Voltar ao índice](../README.md)

# Anotações de texto

> **Status:** ✅ implementado no desktop (Linux/Windows) e mobile (Android), com
> persistência JSON local no diretório de suporte do app.

O Detium permite guardar trechos selecionados de um PDF como anotações nomeadas e
voltar depois ao trecho onde cada uma foi criada (ou à página, quando não há
geometria salva). O sistema vive em uma feature
separada (`lib/features/annotations/`), com as regras em `domain/`, a persistência
em `data/` e todas as interfaces em `presentation/widgets/`.

## Como usar

1. Abra um PDF no leitor e ative a ferramenta **Selecionar texto** na barra
   flutuante.
2. Selecione um trecho (arrastando, duplo clique para palavra, triplo para linha ou
   quádruplo para parágrafo) e abra o menu de contexto.
3. Escolha **Anotar**. O diálogo **Nova anotação** mostra o trecho selecionado, a
   página e permite definir título, descrição opcional e cor da marcação.
4. Ao salvar, a anotação entra na lista do documento e é gravada no arquivo JSON.
   O mesmo trecho também recebe uma **marcação vinculada** (marca-texto) no PDF,
   que assume o que estava marcado como livre. Veja
   [Marcações de texto](ux_markings.md). O leitor confirma com a mensagem
   "Anotação salva.".
5. Toque no **lápis** na AppBar do leitor: o painel lateral direito é ativado como
   uma camada abaixo da AppBar com os cards das anotações do documento atual. Um
   novo toque no lápis desativa o painel.
6. Toque em um card para fechar o painel e chegar ao começo do trecho marcado,
   reutilizando a geometria da marcação vinculada e mantendo o zoom atual. Sem
   marcação vinculada ou geometria, vai apenas até a página salva.
7. Para editar, toque no ícone de **lápis** no card: o diálogo **Editar anotação**
   permite alterar título, descrição e cor. Quando a cor muda, a marcação vinculada
   no PDF também é atualizada e repintada.
8. Para excluir, toque no ícone de **lixeira** no canto do card: a anotação sai do
   painel na hora e é removida do arquivo JSON. As marcações vinculadas a ela também
   são removidas; marcações livres permanecem no PDF.

9. Para excluir todas as anotações do documento, use **Limpar todas** no topo do
   painel e confirme. Os destaques delas também são removidos; marcações livres e
   outros documentos são preservados.

## Painel lateral direito

- No desktop é uma camada (`Positioned` dentro do `Stack` do corpo do leitor),
  posicionada à direita e **abaixo da AppBar** (não é mais um
  `Scaffold.endDrawer`). No celular, `MobileAnnotationsOverlay` apresenta o
  `MobileAnnotationsPanel` como uma **folha inferior** com puxador visual e botão
  de fechar (`close-annotations`).
- O botão de lápis (`Icons.edit`, tooltip **Anotações**, chave `toggle-annotations`)
  na AppBar **ativa e desativa** o painel; quando ativo, o botão fica destacado
  (`isSelected`).
- Enquanto o painel está fechado o widget nem é montado; a largura da camada é de
  360 px e ela cobre o viewer/barra flutuante sem deslocar a página.
- O fundo do painel segue a transparência configurada em **Configurações do
  visualizador** (padrão: global em 20%); com valores altos o PDF aparece por
  trás da lista. Veja [Transparência dos componentes](ux_settings.md#transparência-dos-componentes).
- Lista apenas as anotações do documento aberto, das mais recentes para as mais
  antigas.
- Cada card exibe:
  - **título da anotação** e ícone na cor escolhida;
  - **descrição**, quando existir;
  - **página salva** (`Página N`);
  - **horário de criação estático** (`dd/MM/aaaa HH:mm`), diferente do histórico
    da Home, que usa tempo relativo;
  - o trecho selecionado como prévia (limitado a três linhas).
- O cabeçalho tem o botão **Limpar todas**, desativado quando não há anotações.
- O card inteiro é clicável e leva ao trecho correspondente (ou à página salva,
  quando não há geometria).
- O botão de lápis (`edit-annotation-<id>`, tooltip **Editar anotação**) abre o
  diálogo de edição sem abrir a página.
- O botão de lixeira (`Icons.delete_outline`, tooltip **Remover anotação**) no canto
  superior direito do card remove a anotação sem abrir a página, atualizando o painel
  e o arquivo JSON.
- Estados: progresso enquanto o JSON é carregado, mensagem de lista vazia no
  documento e mensagem quando nenhum documento está disponível.

## Dados e arquivo JSON

- **Arquivo (desktop/mobile):** `<diretório de suporte do app>/annotations/annotations.json`
  (no Linux, dentro de `~/.local/share/` seguindo o diretório do app).
- **Formato:** um objeto UTF-8 com versão de schema e a lista de anotações:

```json
{
  "version": 1,
  "annotations": [
    {
      "id": "1766155800000000-0",
      "documentPath": "/caminho/livro.pdf",
      "documentName": "livro.pdf",
      "name": "Definição de entropia",
      "description": "Resumo do capítulo 3.",
      "color": "yellow",
      "text": "A entropia mede a desordem do sistema.",
      "page": 12,
      "createdAt": "2026-12-19T14:30:00.000"
    }
  ]
}
```

| Campo | Significado |
|---|---|
| `id` | Identificador único gerado na criação |
| `documentPath` | Caminho local do PDF |
| `documentName` | Nome do documento exibido no leitor |
| `name` | Título da anotação informado pelo usuário |
| `description` | Descrição opcional (vazia em anotações antigas) |
| `color` | Cor da marcação vinculada (`yellow`, `green`, `blue`, `pink`, `red`, `gray` ou `cyan`) |
| `text` | Texto selecionado no PDF no momento da anotação |
| `page` | Página salva (1-based) |
| `createdAt` | Data/hora ISO 8601 da criação, exibida de forma estática |

- O arquivo é reescrito em JSON legível (`JsonEncoder.withIndent`) e as gravações
  são encadeadas em segundo plano para não bloquear a interface.
- Anotações são ordenadas pelo horário de criação (mais recentes primeiro).
- Itens inválidos dentro de um arquivo válido são ignorados; arquivo ausente, vazio
  ou com JSON corrompido resulta em lista vazia sem derrubar o app. Arquivos antigos
  sem `description`/`color` continuam válidos e assumem descrição vazia e amarelo.
- As marcações vinculadas ficam em um arquivo separado,
  `<suporte>/markings/markings.json`, com `mode: "annotation"` e `annotationId`
  apontando para a anotação. Detalhes em [Marcações de texto](ux_markings.md).

## Componentes e arquivos

| Componente | Arquivo | Responsabilidade |
|---|---|---|
| Modelo | [`lib/features/annotations/domain/annotation.dart`](../../lib/features/annotations/domain/annotation.dart) | `Annotation`: campos, `toJson`/`fromJson` e igualdade |
| Estado | [`lib/features/annotations/domain/annotations_controller.dart`](../../lib/features/annotations/domain/annotations_controller.dart) | `ChangeNotifier`: carregar, ordenar, filtrar por documento, adicionar, remover e fila de gravação |
| Contrato | [`lib/features/annotations/domain/annotations_repository.dart`](../../lib/features/annotations/domain/annotations_repository.dart) | Interface `loadAll`/`saveAll`/`close` |
| JSON (desktop/mobile) | [`lib/features/annotations/data/json_annotations_repository.dart`](../../lib/features/annotations/data/json_annotations_repository.dart) | Lê/grava o arquivo JSON tolerante a falhas |
| Memória (testes) | [`lib/features/annotations/data/in_memory_annotations_repository.dart`](../../lib/features/annotations/data/in_memory_annotations_repository.dart) | Mesma semântica sem disco |
| Fábrica | [`lib/features/annotations/data/annotations_repository_factory.dart`](../../lib/features/annotations/data/annotations_repository_factory.dart) | Cria o repositório JSON local |
| Painel | [`lib/features/annotations/presentation/widgets/annotations_panel.dart`](../../lib/features/annotations/presentation/widgets/annotations_panel.dart) | Camada lateral direita (`AnnotationsPanel`) com loading, vazio, lista, opacidade do fundo (`opacity`) e desfoque de fundo (`blur`) |
| Painel mobile | [`lib/mobile/annotations/`](../../lib/mobile/annotations/) | `MobileAnnotationsOverlay` (folha inferior com puxador/fechar) e `MobileAnnotationsPanel` (painel compacto) reutilizando `AnnotationsList` |
| Limpar todas | [`clear_annotations_button.dart`](../../lib/features/annotations/presentation/widgets/clear_annotations_button.dart) | Botão dos painéis, com confirmação |
| Card | [`lib/features/annotations/presentation/widgets/annotation_card.dart`](../../lib/features/annotations/presentation/widgets/annotation_card.dart) | Nome, página, horário estático, prévia, toque para abrir e botão de remover |
| Diálogo | [`lib/features/annotations/presentation/widgets/annotation_name_dialog.dart`](../../lib/features/annotations/presentation/widgets/annotation_name_dialog.dart) | Criação/edição com título, descrição, cor e prévia do trecho selecionado |
| Ligação com o app | [`lib/app/controllers/annotations_markings_orchestrator.dart`](../../lib/app/controllers/annotations_markings_orchestrator.dart) | Abre o diálogo, salva a anotação + marcação vinculada, alterna marcação livre, remove em cascata e injeta o painel/callbacks no leitor |
| Integração com o leitor | [`lib/features/viewer/presentation/viewer_page.dart`](../../lib/features/viewer/presentation/viewer_page.dart) | Botão de lápis que ativa/desativa a camada no corpo abaixo da AppBar e navegação à página |
| Menu de seleção | [`lib/features/viewer/presentation/selection/pdf_selection_menu.dart`](../../lib/features/viewer/presentation/selection/pdf_selection_menu.dart) | Itens **Marcar** e **Anotar** ao lado de Copiar/Selecionar tudo; no mobile **Anotar** fica nos três pontinhos |
| Marcação vinculada | [`lib/features/markings/domain/marking.dart`](../../lib/features/markings/domain/marking.dart) e [`markings_controller.dart`](../../lib/features/markings/domain/markings_controller.dart) | `MarkingMode.annotation`, `annotationId` e remoção em cascata |
| Navegação | [`lib/features/viewer/domain/pdf_engine.dart`](../../lib/features/viewer/domain/pdf_engine.dart) | Navegação compartilhada com as marcações: `goToArea` no primeiro retângulo da marcação vinculada e `goToPage` como fallback, preservando o zoom |

## Limitações atuais

- A anotação guarda um trecho de texto e cria uma marcação vinculada; o desenho
  livre com lápis e borracha é uma feature separada (`features/drawing`) e não
  substitui nem edita anotações de texto.
- PDFs escaneados sem camada de texto não selecionam (e, portanto, não geram
  anotação de texto).
- O texto selecionado original não é editável; título, descrição e cor podem ser
  alterados pelo diálogo de edição.
- A persistência é local em JSON (`<suporte>/annotations/annotations.json`)
  no desktop e no mobile; nos testes usa-se o repositório em memória.

## Veja também

- [Implementação do sistema de anotações](../doc_architecture/annotations.md)
- [Visualizador PDF & Ferramentas](ux_viewer.md)
- [Módulo Home e histórico](ux_home.md)
- [Arquitetura Feature-first](../doc_architecture/feature_first.md)
