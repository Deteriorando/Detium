[← Voltar ao índice](README.md)

# Problemas encontrados

Registro de problemas reais do desenvolvimento, com sintoma, causa e solução.

## 1. Suporte web — ✅ removido do projeto

O projeto chegou a ter suporte web com renderização via PDFium/WASM e um script de
`pdf.js` carregado por CDN que não era utilizado. Com a decisão de escopo, o alvo
passou a ser apenas desktop (Linux e Windows) e mobile: a pasta `web/`, as
dependências e o código condicional de Blob URL/fábrica web foram removidos. O trecho
abaixo fica registrado apenas como referência histórica:

```html
<script type="module">
    import * as pdfjsLib from 'https://cdnjs.cloudflare.com/ajax/libs/pdf.js/4.9.155/pdf.min.mjs';
    pdfjsLib.GlobalWorkerOptions.workerSrc = "https://cdnjs.cloudflare.com/ajax/libs/pdf.js/4.9.155/pdf.worker.min.mjs";
    window.pdfjsLib = pdfjsLib;
</script>
```

**Status:** removido junto com o suporte web. Hoje a renderização usa PDFium via
`pdfrx` no desktop e no mobile.

## 2. CMake falha depois de renomear/mover a pasta — ✅ resolvido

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

## 3. Rebuilds amplos a cada notificação — ✅ resolvido

**Sintoma:** sensação de engasgo ao dar zoom (pinch) e ao trocar de página,
principalmente em máquinas mais modestas.

**Causa:** a `PdfViewerPage` dependia do `PdfEngineProvider` inteiro. Cada
`notifyListeners()` (zoom, página, ferramenta) reconstruía AppBar, viewer e barra. O
callback de zoom disparava repetidamente durante o gesto.

**O que foi feito:**

- `PdfRenderView` virou `StatefulWidget` com assinatura própria: só reconstrói o
  `PdfViewer` quando muda algo estrutural (`isLoading`, `hasDocument`,
  `isSelection`, `documentRevision`, origem do arquivo).
- AppBar e overlay da barra têm `ListenableBuilder` próprios; o viewer não é
  reconstruído a cada notificação.
- `PdfEngine.onZoomLevelChanged` atualiza o estado na hora, mas limita a
  notificação à UI a no máximo uma vez a cada **100 ms** (`zoomNotifyInterval`).
- `RepaintBoundary` em volta do viewer e da barra flutuante.
- `PdfEngineProvider.read` permite ler a engine sem assinar notificações.
- Cobertura de testes: `test/features/viewer/pdf_engine_test.dart` verifica o throttle.

**Restante:** trabalho pesado em isolates (por exemplo, abrir arquivos grandes) segue
no plano de [Concorrência](doc_app/concurrency.md).

## 4. Licença do Syncfusion — ✅ resolvido (dependência removida)

O Syncfusion exigia uma chave (Community License) registrada no app; sem ela,
distribuições podiam exibir aviso de versão de avaliação. Na migração para o `pdfrx`
(MIT + PDFium BSD-3-Clause) a dependência foi removida e a pendência deixou de
existir.

## 5. Memória com PDFs grandes — ✅ resolvido com o pdfrx

**Antes:** na web o arquivo inteiro ficava em `Uint8List` na `PdfEngine` além do
cache do viewer (a web foi descontinuada e esse caminho foi removido). No
desktop/mobile a engine mantém apenas o `File` (caminho) e o cache de páginas
rasterizadas com teto de 64 MB.

**Restante:** medições de pico de memória com arquivos grandes em outros alvos
(ver [Tratamento de Memória](doc_render/memory_manager.md)).

## 6. Consumo de RAM alto com PDFs pesados / zoom — ✅ resolvido (troca de renderizador)

**Sintoma:** o processo chegava perto de 1 GB de RSS, principalmente com PDFs
visualmente pesados e zoom entre 200% e 300%.

**Causa:** o `SfPdfViewer` (Syncfusion) rasterizava as páginas visíveis em imagens RGBA
no tamanho `viewport × zoom × devicePixelRatio` e **não expõe limite público do cache
de páginas**. Num PDF de 25 MB com 71 páginas, a sonda release no Linux mediu ~256 MB
ao carregar, ~776 MB a 200%, ~1,08 GB a 250% e ~750 MB após rolar páginas a 100%.

**Solução:** troca do renderizador pelo **`pdfrx`** (PDFium), que aceita orçamento de
cache explícito. Com `maxImageBytesCachedOnMemory` de 64 MB o mesmo PDF fica em ~186 MB
ao carregar, ~201 MB a 225% e ~270 MB rolando páginas — o RSS para de crescer com o
zoom. Detalhes e comparação em [Tratamento de Memória](doc_render/memory_manager.md).

**Armadilha encontrada na migração:** o app **crashava com SIGSEGV** ao abrir o PDF com
o `pdfrx`. A causa era ter **duas cópias do PDFium no mesmo processo** (a do plugin
`syncfusion_pdfviewer_linux` e a do `pdfrx`): o ligador dinâmico resolvia
`FPDF_RenderPageBitmapWithColorScheme_Start` para a biblioteca do Syncfusion e o
crash acontecia em `CPDF_Page::SetRenderContext`. Remover a dependência do Syncfusion
resolveu — as duas bibliotecas não podem coexistir.

**Prevenção:** manter apenas um renderizador PDFium no projeto; ao avaliar outro
pacote, remover o anterior antes de medir.

## 7. Gradle/AGP abaixo do mínimo do Flutter — ✅ resolvido

**Sintoma:** `flutter build apk` falhava com:

```
Error: Your project's Gradle version (9.1.0) is lower than Flutter's minimum
supported version of 9.3.1. Please upgrade your Gradle version.
```

e, depois de subir o Gradle, com:

```
Error: Your project's Android Gradle Plugin version (9.0.1) is lower than
Flutter's minimum supported version of 9.1.1.
```

**Causa:** o projeto foi criado com versões de Gradle/AGP mais antigas do que as
mínimas exigidas pela versão atual do Flutter.

**Solução:** `gradle-9.3.1-all.zip` no
`android/gradle/wrapper/gradle-wrapper.properties` e
`com.android.application` **9.1.1** em `android/settings.gradle.kts`. Também foi
adicionado `/build/` ao `android/.gitignore` para não versionar artefatos do Gradle.

**Prevenção:** depois de atualizar o Flutter, rodar `flutter build apk` para pegar
essas incompatibilidades cedo.

**Restante:** o Flutter 3.50 avisa que em breve exigirá Gradle **9.5.0**, AGP
**9.3.1** e Kotlin **2.4.20** (hoje 9.3.1 / 9.1.1 / 2.4.10 já compilam, com avisos).
Subir essas versões é uma tarefa separada, para não misturar com a migração do
renderizador.

## 8. Android não compila: `file_picker` 11 aplica KGP — ✅ resolvido

**Sintoma:** com Gradle/AGP atualizados (item 7), `flutter build apk` chega ao
`compileReleaseJavaWithJavac` e falha com:

```
error: cannot find symbol
  flutterEngine.getPlugins().add(new com.mr.flutter.plugin.filepicker.FilePickerPlugin());
  symbol: class FilePickerPlugin
```

**Causa:** o Flutter 3.50 usa *Built-in Kotlin*; plugins que ainda aplicam o Kotlin
Gradle Plugin (KGP) por conta própria (caso do `file_picker` **11.0.2**) não têm as
classes Kotlin compiladas, então o registrant Java não encontra o plugin. O Flutter
avisa:

```
WARNING: Your app uses the following plugins that apply Kotlin Gradle Plugin (KGP): file_picker
Future versions of Flutter will fail to build if your app uses plugins that apply KGP.
```

**Observação:** o problema é anterior à migração do renderizador — antes dele a build
parava antes, na validação de versão do Gradle.

**Solução:** `file_picker` atualizado de **11.0.2** para **13.6.3**, a linha
federada (`android_file_picker`, `file_picker_linux`, `file_picker_darwin`,
`windows_file_picker`), que não aplica KGP e é compatível com o Built-in Kotlin do
Flutter 3.50. Na 13.x a seleção de um arquivo passou a ser
`FilePicker.pickFile()`, que devolve `PlatformFile?` (`null` ao cancelar), e
`pickValidatedPdf` foi ajustado para essa API. O registrant do macOS passou a
importar `file_picker_darwin`.

**Validação:** `flutter build apk --debug` e `flutter build apk` (release)
concluíram gerando os APKs (`app-debug.apk` e `app-release.apk`). `flutter analyze`
segue sem avisos e os 106 testes passam.

**Prevenção:** rodar `flutter build apk` depois de atualizar o Flutter ou
plugins, para detectar cedo plugins que ainda apliquem KGP.

## 9. Zoom pelo teclado fora dos limites/atalhos da engine — ✅ resolvido

**Sintoma:** o zoom pelo teclado dependia dos atalhos internos do `pdfrx`: só
funcionava com o foco no visualizador, não tinha `Ctrl/Cmd + 0`, e os passos/limites
não eram os mesmos da barra flutuante.

**Solução:** `handleZoomShortcut` (`presentation/input/keyboard_zoom.dart`) encaminha
`Ctrl/Cmd` + `+`/`=`/`-`/`0` para `PdfEngine.zoomIn/zoomOut/resetZoom`, com os mesmos
passos de 25% e faixa de 100%–300%. O `PdfViewer` recebe `onKey` (interceptando antes
dos atalhos internos) com `autofocus`, e um `Focus` na `PdfViewerPage` mantém os
atalhos ativos quando o foco está nos botões da barra/AppBar. Coberto por
`test/features/viewer/keyboard_zoom_test.dart`.

## 10. Memória não cai ao fechar o visualizador — ✅ resolvido (Linux/glibc)

**Sintoma:** depois de abrir e fechar o leitor várias vezes, o RSS do Detium subia
a cada ciclo mesmo com a `PdfViewerPage` destruída; parecia que nada era liberado
ao sair do visualizador.

**Causa:** não era vazamento de objetos Dart/pdfrx/PDFium — o documento era
descartado e o `PdfViewer.dispose()` soltava imagens/listeners. No Linux, imagens e
fontes rasterizadas grandes eram alocadas e liberadas em threads do rasterizador e
ficavam retidas nas arenas secundárias do `malloc` (glibc): `malloc_stats()` mostrou
arenas com 48/33/17 MB de `system bytes` e menos de 0,3 MB em uso, que o
`malloc_trim(0)` sozinho não devolvia ao SO. O RSS ficava ~30–50 MB acima do piso e
crescia por ciclo.

**Solução:**

- `linux/runner/main.cc`: `mallopt(M_MMAP_THRESHOLD, 128 * 1024)` e
  `M_TRIM_THRESHOLD` para buffers grandes irem via `mmap` e voltarem ao SO ao serem
  liberados.
- `lib/core/memory/native_memory_trimmer.dart`: `malloc_trim(0)` via FFI no Linux
  (no-op nas demais plataformas), chamado por `PdfEngine.dispose()` após o
  `PdfViewer` ser desmontado.

**Validação:** sonda release com `PdfEngine`/`PdfRenderView` reais e
`test/fixtures/pdftest.pdf` (481 páginas), 20 ciclos de abrir → rolar/zoom → fechar:
o pico caiu de ~225–260 MB para ~160–173 MB e o RSS pós-fechamento estabilizou em
~160–171 MB (antes ~225–260 MB e subindo). Detalhes em
[Tratamento de Memória](doc_render/memory_manager.md).

**Limitação:** o `mallopt`/`malloc_trim` é específico de Linux/glibc; Windows e
mobile ainda precisam de medição equivalente (o trim é no-op nesses alvos).

**Prevenção:** ao adicionar caches/buffers nativos grandes, medir o RSS após fechar
a tela em ciclos repetidos — não só o pico com o visualizador aberto.

## Template para novos registros

```markdown
## N. Título curto

**Sintoma:** ...
**Causa:** ...
**Solução:** ...
**Prevenção:** ...
```
