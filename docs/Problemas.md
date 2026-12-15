[← Voltar ao índice](README.md)

# Problemas encontrados

Registro de problemas reais do desenvolvimento, com sintoma, causa e solução.

## 1. Renderização na web

Bem hoje, consegui avançar na parte de renderização gráfica na web e desktop junto com a
IA, tentamos usar código para fazer funcionar a parte gráfica da web, mas não funcionou
a solução foi usar um pedaço de código js/html no head da página web.

```html
<script type="module">
    import * as pdfjsLib from 'https://cdnjs.cloudflare.com/ajax/libs/pdf.js/4.9.155/pdf.min.mjs';
    pdfjsLib.GlobalWorkerOptions.workerSrc = "https://cdnjs.cloudflare.com/ajax/libs/pdf.js/4.9.155/pdf.worker.min.mjs";
    window.pdfjsLib = pdfjsLib;
</script>
```

**Status:** o script continua em `web/index.html`, mas **não é utilizado** pelo app —
hoje a renderização é feita pelo Syncfusion. Ele fica como referência para o dia em
que um renderizador próprio (baseado em pdf.js) for avaliado.

## 2. CMake falha depois de renomear/mover a pasta

**Sintoma:**

```
CMake Error: The current CMakeCache.txt directory ... is different than the
directory ... where CMakeCache.txt was created.
```

**Causa:** o `CMakeCache.txt` guarda caminhos absolutos. Depois de mover
`PDFReader/pdf_reader` para `Detium/detium`, o cache continuou apontando para o
caminho antigo.

**Solução:** limpar o build e regenerar.

```bash
flutter clean
flutter pub get
flutter run -d linux
```

**Prevenção:** sempre rodar `flutter clean` após renomear a pasta do projeto.

## 3. Rebuilds amplos a cada notificação (performance)

**Sintoma:** sensação de engasgo ao dar zoom (pinch) e ao trocar de página,
principalmente em máquinas mais modestas.

**Causa:** a `PdfViewerPage` depende do `PdfEngineProvider` inteiro. Cada
`notifyListeners()` (zoom, página, ferramenta) reconstrói AppBar, viewer e barra. O
callback de zoom dispara repetidamente durante o gesto.

**Correção planejada:** isolar rebuilds por widget, limitar a atualização do rótulo
de zoom e adicionar `RepaintBoundary`. Detalhes em
[Concorrência (interface)](doc_app/concurrency.md).

## 4. Licença do Syncfusion não registrada

O pacote exige uma chave (Community License gratuita) registrada no app. Sem isso,
distribuições podem exibir aviso de versão de avaliação. Ver
[Renderizador](doc_render/renderer.md).

## 5. Memória na web com PDFs grandes

Na web o arquivo inteiro é mantido em `Uint8List` além do cache do viewer. Ver
[Tratamento de Memória](doc_render/memory_manager.md).

## Template para novos registros

```markdown
## N. Título curto

**Sintoma:** ...
**Causa:** ...
**Solução:** ...
**Prevenção:** ...
```
