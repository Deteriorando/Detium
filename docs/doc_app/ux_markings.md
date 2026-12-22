[← Voltar ao índice](../README.md)

# Marcações de texto (marca-texto)

> **Status:** ✅ implementado. Marcação livre e marcação vinculada às anotações,
> com persistência JSON local no desktop/mobile.

O Detium permite destacar trechos do PDF como um marca-texto. A marcação é salva
com a geometria exata do texto selecionado e reaparece ao reabrir o documento, em
qualquer zoom.

## Dois modos

| Modo | Como é criado | O que acontece ao remover |
|---|---|---|
| **Livre** | Botão **Marcar seleção** na barra flutuante ou item **Marcar** no menu de contexto | Permanece no PDF; não depende de anotação |
| **Vinculado à anotação** | Automaticamente ao salvar uma anotação de texto | É removido junto da anotação |

O modo fica salvo no campo `mode` (`free`/`annotation`). No modo vinculado, o campo
`annotationId` aponta para a anotação que originou o destaque.

## Como usar

1. Abra um PDF e ative a ferramenta **Selecionar texto** na barra flutuante.
2. Selecione um trecho.
3. Para uma marcação livre:
   - clique no botão de marca-texto (`Icons.highlight_alt`, tooltip
     **Marcar seleção**) na barra flutuante; ou
   - abra o menu de contexto e escolha **Marcar**.
4. O destaque aparece imediatamente. Se a seleção incluir texto já marcado, os
   quadrados já cobertos são ignorados e só as áreas novas são destacadas — não há
   sobreposição nem escurecimento acumulado.
   - Se a seleção corresponder exatamente a uma **marcação livre**, clicar em
     **Marcar** de novo remove a marcação (alterna liga/desliga).
   - Se a seleção já estiver toda coberta por outras marcações (por exemplo, só um
     trecho de uma marcação livre maior ou uma marcação vinculada a anotação), o
     app mostra **"esta parte do texto já está marcada."**.
5. Para criar uma anotação já com marcação, escolha **Anotar** no menu de contexto,
   dê um nome e salve. A anotação e o destaque são criados juntos; áreas já marcadas
   são ignoradas e, se o trecho inteiro já estiver marcado, a anotação é salva e a
   marcação existente é mantida. Marcações vinculadas a anotações não são removidas
   ao marcar o trecho de novo: só saem quando a anotação é excluída pelo botão de
   lixeira do painel.

Se o botão for acionado sem seleção, o app mostra **"Selecione um texto para
marcar."**. Se a seleção não tiver geometria utilizável, mostra **"Não foi possível
marcar este trecho."**.

## Aparência

- O destaque usa a cor escolhida em **Configurações → Visualizador → Marca-texto**
  (amarelo por padrão), aplicada com transparência sobre o texto.
- O modelo também prevê verde, azul e rosa; a escolha vale para as próximas
  marcações livres e vinculadas.
- Ainda não há borracha ou edição da marcação.

## Persistência

As marcações ficam em:

```text
<diretório de suporte do app>/markings/markings.json
```

Exemplo de conteúdo:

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

- `spans` guarda um ou mais trechos (uma seleção pode atravessar páginas).
- `rects` usa coordenadas da página PDF, por isso o destaque acompanha zoom e
  redimensionamento.
- As gravações são encadeadas em segundo plano e não bloqueiam a leitura.
- Itens inválidos em um arquivo válido são ignorados; arquivo ausente, vazio ou
  corrompido resulta em lista vazia sem derrubar o app.
- Não há repositório de marcações em memória no app: a persistência é sempre JSON.

## Relação com as anotações

- A anotação continua sendo o registro nomeado com texto, página e horário no painel
  lateral.
- A marcação é o destaque visual no PDF.
- Ao excluir uma anotação pelo painel, as marcações vinculadas também são removidas.
- Marcações livres não aparecem no painel de anotações; elas apenas permanecem
  pintadas no documento.

## Componentes e arquivos

| Componente | Arquivo | Responsabilidade |
|---|---|---|
| Modelo | [`lib/features/markings/domain/marking.dart`](../../lib/features/markings/domain/marking.dart) | `Marking`, `MarkingMode`, `MarkingColor`, `MarkingSpan` e `MarkingRect` |
| Estado | [`lib/features/markings/domain/markings_controller.dart`](../../lib/features/markings/domain/markings_controller.dart) | Carregar, adicionar, remover, filtrar e enfileirar gravações |
| Contrato | [`lib/features/markings/domain/markings_repository.dart`](../../lib/features/markings/domain/markings_repository.dart) | Interface `loadAll`/`saveAll`/`close` |
| JSON | [`lib/features/markings/data/json_markings_repository.dart`](../../lib/features/markings/data/json_markings_repository.dart) | Lê/grava `<suporte>/markings/markings.json` |
| Fábrica | [`lib/features/markings/data/markings_repository_factory.dart`](../../lib/features/markings/data/markings_repository_factory.dart) | Cria o repositório JSON |
| Seleção com geometria | [`lib/features/viewer/domain/selection/selection_markup.dart`](../../lib/features/viewer/domain/selection/selection_markup.dart) | `SelectionMarkup`/`SelectionSpan` com os retângulos da seleção |
| Leitura da seleção | [`lib/features/viewer/presentation/selection/pdf_selection_controller.dart`](../../lib/features/viewer/presentation/selection/pdf_selection_controller.dart) | `selectedMarkup()` e ações de cópia/seleção |
| Menu | [`lib/features/viewer/presentation/selection/pdf_selection_menu.dart`](../../lib/features/viewer/presentation/selection/pdf_selection_menu.dart) | Itens **Marcar**, **Anotar**, **Copiar** e **Selecionar tudo**; no mobile **Marcar** é um ícone da caixa compacta e **Anotar** fica nos três pontinhos |
| Botão | [`lib/features/viewer/presentation/widgets/floating_toolbar.dart`](../../lib/features/viewer/presentation/widgets/floating_toolbar.dart) | Botão **Marcar seleção** (chave `create-free-marking`) |
| Pintura | [`lib/features/markings/domain/marking_overlay.dart`](../../lib/features/markings/domain/marking_overlay.dart) e [`render/pdf_render_view.dart`](../../lib/features/viewer/presentation/render/pdf_render_view.dart) | `MarkingOverlaySpan`, `MarkingOverlayBuilder` e `pagePaintCallbacks` |
| Composição | [`lib/app/controllers/annotations_markings_orchestrator.dart`](../../lib/app/controllers/annotations_markings_orchestrator.dart) | Converte a seleção, salva marcação livre/vinculada, remove em cascata e injeta a pintura no leitor |

## Limitações atuais

- Sem borracha ou edição da marcação; a cor é escolhida na tela de configurações.
- PDFs escaneados sem camada de texto não permitem seleção (e, portanto, não geram
  marcação).
- Não há lista/painel de marcações; a remoção de uma marcação livre ainda não tem
  interface.
- A marcação é vinculada ao caminho local do PDF; mover o arquivo faz o app tratá-lo
  como outro documento.

## Veja também

- [Implementação técnica das marcações](../doc_architecture/markings.md)
- [Anotações de texto](ux_annotations.md)
- [Visualizador PDF & Ferramentas](ux_viewer.md)
- [Módulo Home e histórico](ux_home.md)
