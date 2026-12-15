[← Voltar ao índice](README.md)

# Problemas encontrados

## Renderização na web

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
