[← Voltar ao índice](../README.md)

# Tratamento de Memória

> **Status:** 📝 documenta o comportamento atual e o que precisa ser feito.

## Modelo atual

| Situação | O que fica na memória | Quando é liberado |
|---|---|---|
| Desktop/mobile | `File` (apenas o caminho) + páginas renderizadas em cache pelo Syncfusion | Ao trocar/fechar o documento e no `dispose` |
| Web | `Uint8List` com o arquivo inteiro + cache interno do viewer | Ao trocar/fechar o documento e no `dispose` |

- `PdfEngine.clear()` anula `_pdfBytes`, `_pdfFile`, `_archiveName` e reseta
  página/zoom.
- `PdfEngine.dispose()` descarta o `PdfViewerController` e marca a engine como
  descartada (notificações tardias são ignoradas).
- Não existe limite de cache, nem descarte de páginas por distância da página atual —
  o gerenciamento é inteiramente do Syncfusion.

## Riscos

- **Web:** PDFs grandes ocupam memória proporcional ao tamanho do arquivo (dois
  consumidores: `_pdfBytes` e o viewer). Em arquivos de centenas de MB o navegador
  pode travar a aba.
- **Sem teto de cache:** abrir vários documentos grandes em sequência mantém
  pressão de memória até o GC agir.
- **Sem métricas:** não há medição de pico de memória por documento.

## Plano

1. **Web:** carregar via URL temporária (*blob*) em vez de bytes Dart, quando o
   renderizador permitir, reduzindo cópias.
2. **Política de cache:** limite por documento (ex.: N páginas ao redor da atual) e
   descarte de páginas distantes.
3. **Fechar documento explicitamente:** ação "Fechar" na AppBar chamando `clear()`.
4. **Medição:** teste com PDFs de tamanhos diferentes (5, 50, 200 MB) registrando
   pico de memória por plataforma.
5. **Reabertura:** não manter bytes de arquivos que já não estão visíveis.
