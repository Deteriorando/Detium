[← Voltar ao índice](../README.md)

# Renderizador de PDF

> **Status:** 📝 documenta a implementação atual (Syncfusion) e a direção futura.

## Implementação atual

A renderização é delegada ao pacote **`syncfusion_flutter_pdfviewer`**. Não há motor
próprio no projeto.

| Plataforma | Widget usado | Entrada |
|---|---|---|
| Desktop/mobile | `SfPdfViewer.file(File)` | caminho do arquivo escolhido no `file_picker` |
| Web | `SfPdfViewer.memory(Uint8List)` | bytes carregados com `withData: true` |

O widget é montado em `lib/render/pdf_render_view.dart` com:

- `controller`: o mesmo `PdfViewerController` da `PdfEngine` (zoom e páginas);
- `enableTextSelection`: derivado de `PdfEngine.isSelection`;
- `onDocumentLoaded`: informa a contagem de páginas;
- `onPageChanged`: sincroniza a página atual;
- `onZoomLevelChanged`: sincroniza o zoom.

A chave do widget (`ValueKey(bytes.lengthInBytes)` / `ValueKey(file.path)`) garante
que trocar de documento recrie o viewer, preservando o estado ao navegar.

### Licença

O Syncfusion é gratuito sob a **Community License**, mas exige registro da chave no
app (normalmente no `main`, antes do `runApp`) para uso em distribuição. O projeto
ainda não registra chave.

### Limitações relevantes

- As ferramentas visuais (marca-texto, desenho) não são expostas pelo viewer; anotar
  exige uma camada de canvas própria sobre a página.
- O visual do viewer é pouco customizável (fundo, margens, cabeçalho de scroll).
- O custo de rebuild da árvore a cada notificação da engine afeta a fluidez
  (ver [Problemas](../Problemas.md)).

## Fluxo resumido

```
file_picker ──> PdfEngine (File | Uint8List)
                     │
                     ├─> PdfRenderView (SfPdfViewer)
                     │        │ onDocumentLoaded / onPageChanged / onZoomLevelChanged
                     └────────┴─> PdfEngine (página, total, zoom) ──> FloatingToolbar
```

## Direção futura

- Encapsular o renderizador atrás de uma interface (`PdfRenderer`) para permitir
  trocar a biblioteca sem tocar na apresentação.
- Avaliar um motor próprio/alternativo apenas se as limitações acima bloquearem
  funcionalidades centrais (anotações, modo escuro real, miniaturas).
- Pré-renderização de páginas visíveis + cache para abertura mais rápida
  (ver [Tratamento de Memória](memory_manager.md)).
