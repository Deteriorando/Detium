[← Voltar ao índice](../README.md)

# Concorrência e Isolates (Renderização)

> **Status:** 📝 estado atual + plano.

## Estado atual

- O pipeline de renderização é **síncrono do ponto de vista do app**: o trabalho
  pesado acontece dentro do `PdfViewer`/PDFium (nativo em desktop e mobile, WASM com
  worker na web), não em isolates Dart.
- Ao abrir um arquivo, o `file_picker` e a criação do Blob URL (na web) ocorrem
  na thread principal.
- A sincronização com a UI é feita por callbacks do viewer, que atualizam a
  `PdfEngine` e disparam `scheduleMicrotask` para notificar sem quebrar o
  build/layout.
- Não há cancelamento: se o usuário trocar de arquivo durante uma operação, o
  resultado antigo pode ser descartado apenas ao chegar.

## Riscos

- Arquivos grandes na web (leitura + decodificação) podem travar a UI por segundos.
- Geração de miniaturas/sumários (quando existir) na thread principal causaria
  engasgos visíveis.

## Plano

1. **Leitura de arquivo em isolate:** `Isolate.run` para ler bytes de disco e
   validar o PDF antes de entregar ao viewer.
2. **Miniaturas e texto em isolates:** gerar em segundo plano, com fila e limite de
   concorrência.
3. **Cancelamento por documento:** cada abertura recebe um identificador; resultados
   de documentos antigos são descartados.
4. **Progresso real:** reportar etapas (lendo → decodificando → renderizando) para
   a UI exibir um estado de carregamento honesto.

> Veja também [Concorrência na interface](../doc_app/concurrency.md).
