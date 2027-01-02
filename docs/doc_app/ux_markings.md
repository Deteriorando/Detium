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
| **Livre** | Item **Marcar** no menu de contexto | Permanece no PDF; não depende de anotação |
| **Vinculado à anotação** | Automaticamente ao salvar uma anotação de texto | É removido junto da anotação |

O modo fica salvo no campo `mode` (`free`/`annotation`). No modo vinculado, o campo
`annotationId` aponta para a anotação que originou o destaque.

## Como usar

1. Abra um PDF e ative a ferramenta **Selecionar texto** na barra flutuante.
2. Selecione um trecho.
3. Para uma marcação livre, abra o menu de contexto e escolha **Marcar**. Com
   **Escolher cor antes de marcar** ligada, o app pede a cor antes de salvar.
4. O destaque aparece imediatamente. O mesmo item também remove:
   - se a seleção corresponder a uma **marcação livre**, ela é removida;
   - se o trecho já estiver todo marcado (por exemplo, só uma parte de uma
     marcação maior), as marcações livres sob a seleção são removidas
     **inteiras**;
   - se o trecho pertencer só a anotações, o app mostra **"esta parte do texto já
     está marcada."** e o destaque permanece;
   - se a seleção misturar texto marcado e não marcado, apenas a parte nova é
     destacada, sem sobreposição nem escurecimento acumulado.

   Para remover ou para mostrar o aviso, a cor nunca é pedida.
5. Para criar uma anotação já com marcação, escolha **Anotar** no menu de contexto,
   dê um nome e salve. A anotação e o destaque são criados juntos. A anotação
   **assume** o que estava marcado como livre: a marcação livre totalmente coberta
   é removida e a parcialmente coberta fica só com o que sobrou. Áreas de outra
   anotação são ignoradas. Ao excluir a anotação, a marcação livre antiga não
   volta.

## Gerenciar marcações

O botão **Gerenciar marcações** na AppBar do leitor abre a lista do documento
atual (painel lateral no desktop, folha inferior no celular).

- A lista mostra as marcações livres e os registros antigos ou inválidos. Os
  destaques de anotações não aparecem nela.
- Tocar em um card fecha o painel e leva ao começo do trecho, mantendo o zoom.
  Registros inválidos não são clicáveis; sem geometria salva, o leitor vai apenas
  até a página. O clique nas anotações usa a mesma navegação compartilhada,
  aproveitando a geometria da marcação vinculada.
- A lixeira do card remove só aquela marcação.
- **Limpar todas** pede confirmação e remove as marcações livres e os registros
  inválidos do documento. Destaques de anotações e outros documentos são
  preservados.

Se a seleção não tiver geometria utilizável, o app mostra **"Não foi possível
marcar este trecho."**.

## Aparência

- As cores disponíveis são amarelo (padrão), verde, azul, rosa, vermelho,
  cinza e ciano, aplicadas com
  transparência sobre o texto. A cor padrão fica em **Configurações →
  Visualizador → Marca-texto**.
- Com **Escolher cor antes de marcar** **desligada**, todas as marcações livres,
  inclusive as antigas, são exibidas na cor padrão atual.
- Com a opção **ligada**, cada marcação livre é exibida na própria cor.
- A cor salva no JSON não muda ao alternar a opção.
- Destaques de anotações mantêm a cor com que foram criados.
- Ainda não há borracha ou edição da marcação (a borracha existente é do desenho
  livre, em `features/drawing`).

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
- Ao excluir anotações pelo painel (uma ou **Limpar todas**), as marcações
  vinculadas também são removidas.
- Marcações livres não aparecem no painel de anotações, e destaques de anotações
  não aparecem na lista de marcações.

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
| Comparação e geometria | [`marking_comparison.dart`](../../lib/features/markings/domain/marking_comparison.dart) e [`marking_geometry.dart`](../../lib/features/markings/domain/marking_geometry.dart) | Trecho repetido ou tocado pela seleção e subtração de áreas |
| Cor e destaques | [`marking_coordinator.dart`](../../lib/features/markings/domain/marking_coordinator.dart) | Converte a seleção, decide a cor exibida e monta os destaques |
| Lista | [`lib/features/markings/presentation/widgets/`](../../lib/features/markings/presentation/widgets/) | Painel, card, diálogo de cor e confirmação de limpeza |
| Pintura | [`lib/features/markings/domain/marking_overlay.dart`](../../lib/features/markings/domain/marking_overlay.dart) e [`render/pdf_render_view.dart`](../../lib/features/viewer/presentation/render/pdf_render_view.dart) | `MarkingOverlaySpan`, `MarkingOverlayBuilder` e `pagePaintCallbacks` |
| Composição | [`lib/app/controllers/annotations_markings_orchestrator.dart`](../../lib/app/controllers/annotations_markings_orchestrator.dart) | Converte a seleção, salva marcação livre/vinculada, remove em cascata e injeta a pintura no leitor |

## Limitações atuais

- Sem borracha ou edição da marcação (a cor não pode ser trocada pelo card).
- Uma marcação livre recortada por uma anotação continua exibindo o texto
  original inteiro no card.
- PDFs escaneados sem camada de texto não permitem seleção (e, portanto, não geram
  marcação).
- A marcação é vinculada ao caminho local do PDF; mover o arquivo faz o app tratá-lo
  como outro documento.

## Veja também

- [Implementação técnica das marcações](../doc_architecture/markings.md)
- [Anotações de texto](ux_annotations.md)
- [Visualizador PDF & Ferramentas](ux_viewer.md)
- [Módulo Home e histórico](ux_home.md)
