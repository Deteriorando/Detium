[← Voltar ao índice](../README.md)

# Guia de desenvolvimento

> Para o passo a passo de build local e do GitHub Actions, incluindo
> publicação de releases, veja [Builds e GitHub Actions](builds.md).

## Pré-requisitos

| Ferramenta | Versão usada | Observação |
|---|---|---|
| Flutter | 3.50+ (stable) | inclui o Dart 3.14 |
| Dart | 3.14+ | vem com o Flutter |
| Android SDK | 36.1 | necessário apenas para Android |
| Linux toolchain | `clang`, `cmake`, `ninja`, GTK 3 | necessário para desktop Linux |
| Toolchain C (Linux/Windows) | `clang`/MSVC | o `pdfrx` compila uma pequena biblioteca nativa para serializar o acesso ao PDFium |

Confira o ambiente com `flutter doctor`. Todos os itens devem estar verdes para a
plataforma que você vai usar.

Alvos mínimos das plataformas Apple (exigência do PDFium via `pdfrx`): **iOS 15** e
**macOS 12**. No Android o PDFium é empacotado como biblioteca nativa e não há
configuração extra.

## Comandos

```bash
flutter pub get                 # dependências
flutter run -d linux            # desktop Linux
flutter run -d windows          # desktop Windows (host Windows)
flutter run -d <device>         # Android/iOS

flutter analyze                 # análise estática
flutter test                    # testes
flutter build linux --release
flutter build windows --release
flutter build apk --release
./tool/build_appimage.sh        # AppImage Linux x86_64 em build/Detium-<versão>-x86_64.AppImage
./tool/build_and_copy_appimage.sh  # gera a AppImage e copia para <Área de trabalho>/build
./tool/build_release.sh         # gera APK + AppImage em build/dist e copia para <Área de trabalho>/build
.\tool\build_windows.ps1        # instalador Windows em build\dist (host Windows)
```

## AppImage (Linux x86_64)

O script `tool/build_appimage.sh` roda `flutter build linux --release`, monta um
`AppDir` em `build/appimage/Detium.AppDir` com o bundle, `AppRun`, `.desktop` e
ícone (`packaging/linux/`) e gera `build/Detium-<versão>-x86_64.AppImage` com o
`appimagetool`.

```bash
./tool/build_appimage.sh                # build completo + AppImage
./tool/build_appimage.sh --skip-build   # reaproveita o último bundle Linux
./tool/build_appimage.sh -o /tmp/Detium.AppImage

./tool/build_and_copy_appimage.sh       # build + AppImage + cópia em <Área de trabalho>/build
./tool/build_and_copy_appimage.sh --skip-build
./tool/build_and_copy_appimage.sh --dest /tmp/entrega
```

O `tool/build_and_copy_appimage.sh` chama o `build_appimage.sh` e copia o
arquivo gerado para a pasta `build` da Área de trabalho detectada por
`xdg-user-dir DESKTOP` (com fallback para `~/Área de trabalho`, `~/Área de
Trabalho` e `~/Desktop`), criando-a se necessário. Use `--dest DIR` para
escolher outro destino.

Para gerar e entregar os dois artefatos de uma vez, use o script de release:

```bash
./tool/build_release.sh                # APK Android + AppImage Linux
./tool/build_release.sh --skip-build   # reaproveita os builds já existentes
./tool/build_release.sh --skip-android # somente AppImage
./tool/build_release.sh --skip-appimage # somente APK
./tool/build_release.sh --no-copy      # apenas build/dist, sem copiar
./tool/build_release.sh -d /tmp/entrega
```

O `tool/build_release.sh` roda `flutter build apk --release` (quando aplicável),
chama o `build_appimage.sh` e reúne os artefatos versionados em `build/dist`:
`Detium-<versão>.apk` e `Detium-<versão>-x86_64.AppImage`. Em seguida copia
ambos para `build` dentro da Área de trabalho (ou para o diretório indicado por
`--dest`).

- O `appimagetool` e o runtime type2 são baixados na primeira execução para
  `~/.cache/detium/`; defina `APPIMAGETOOL=/caminho` ou
  `APPIMAGE_RUNTIME_FILE=/caminho` para usar binários próprios. A execução usa
  `APPIMAGE_EXTRACT_AND_RUN=1`, então não exige FUSE no build.
- O script exige host Linux **x86_64** e os mesmos pré-requisitos do build Linux
  do Flutter (`clang`, `cmake`, `ninja`, GTK 3).
- A AppImage empacota o executável, `libapp.so`, PDFium (`libpdfium.so`) e SQLite
  (`libsqlite3.so`) do bundle. GTK 3/GLib, OpenGL e glibc continuam vindo do
  sistema; por isso a compatibilidade do binário é com desktops x86_64 com glibc
  igual ou mais nova que a da máquina de build (aqui, Linux Mint 22.3 / Ubuntu
  24.04). Para distribuir em distros mais antigas, gere em uma base mais antiga.
- Para executar em sistemas sem FUSE 2:
  `./Detium-0.6.0-x86_64.AppImage --appimage-extract-and-run`.

## Instalador Windows (x64)

O Flutter não faz cross-compile de desktop Windows a partir do Linux: o instalador
precisa ser gerado em um host Windows com o toolchain configurado.

Pré-requisitos no host Windows:

- Flutter 3.50+ com `flutter doctor` aprovando o toolchain Windows (Visual Studio
  com o workload **Desenvolvimento para desktop com C++**).
- Inno Setup 6.3 ou superior (com a tradução `BrazilianPortuguese.isl`).

Gere o app release e o instalador por usuário com:

```powershell
.\tool\build_windows.ps1                # build completo + instalador
.\tool\build_windows.ps1 -SkipBuild     # reaproveita build\windows\x64\runner\Release
.\tool\build_windows.ps1 -OutputDir C:\entrega
.\tool\build_windows.ps1 -Iscc "C:\Program Files (x86)\Inno Setup 6\ISCC.exe"
```

Também é possível usar `tool\build_windows.bat` com os mesmos argumentos. O
script compila `packaging\windows\detium.iss` e gera
`build\dist\Detium-<versão>-windows-setup.exe`, com o mesmo nome usado pela
atualização automática. A instalação é por usuário em
`%LOCALAPPDATA%\Programs\Detium`, e os dados do app em `%APPDATA%` são mantidos
entre versões e desinstalação.

O instalador não é assinado digitalmente por padrão; para distribuir sem o aviso
do SmartScreen, assine o `.exe` do app e o instalador com um certificado de code
signing. O script também pode ser colocado no diretório do Inno Setup no PATH ou
configurado pela variável de ambiente `ISCC`.

### GitHub Actions

Os workflows em `.github/workflows/` geram AppImage Linux (`linux.yml`), APK
Android (`android.yml`) e instalador Windows (`windows.yml`), tanto por execução
manual (`workflow_dispatch`, pelo botão **Run workflow** na aba **Actions**)
quanto por push de tag `v*`. Eles publicam artifacts que podem ser baixados na
execução; a criação da release no GitHub é manual. O passo a passo está em
[Builds e GitHub Actions](builds.md).

O instalador Windows gerado continua sem assinatura digital; o aviso do
SmartScreen só é removido com um certificado de code signing configurado no
runner.

## Estrutura

```text
lib/
├── main.dart                         # runApp(const DetiumApp())
├── app/
│   ├── app.dart                      # DetiumApp: composição, tema e ciclo de vida
│   └── controllers/                  # páginas, anotações/marcações e histórico
├── core/
│   ├── database/app_database.dart    # SQLite (sqflite no mobile, FFI no desktop)
│   ├── platform/app_platform.dart    # detecção central desktop/mobile
│   ├── storage/atomic_file.dart      # Escrita atômica (tmp + rename) dos JSONs
│   └── widgets/                      # BlockingWaitOverlay e mensagens de espera
├── mobile/                           # exclusivo Android/iOS
│   ├── annotations/                  # folha inferior e painel compacto
│   └── platform/                     # fábrica nativa do SQLite
└── features/
    ├── annotations/
    │   ├── data/                     # JSON local e fábrica do repositório
    │   ├── domain/                   # Annotation, controller e contrato do repositório
    │   └── presentation/
    │       └── widgets/              # card, diálogo e painel lateral direito
    ├── markings/
    │   ├── data/                     # JSON local e fábrica do repositório
    │   └── domain/                   # Marking, enums, controller e contrato
    ├── settings/
    │   ├── data/                     # JSON local e fábrica do repositório
    │   ├── domain/                   # AppSettings, enums e controller
    │   └── presentation/
    │       ├── settings_page.dart    # configurações gerais do app
    │       ├── viewer_settings_page.dart # configurações do visualizador
    │       └── widgets/              # seções, conteúdo do app e do visualizador
    ├── home/
    │   └── presentation/
    │       ├── home_page.dart
    │       └── widgets/recent_book_tile.dart
    ├── history/
    │   ├── data/                     # SQLite local e fábrica do repositório
    │   └── domain/                   # ReadingHistory, entry e contrato do repositório
    └── viewer/
        ├── data/                     # pdf_file_picker.dart (seletor e validação)
        ├── domain/
        │   ├── pdf_engine.dart       # PdfEngine (ChangeNotifier)
        │   ├── pdf_selection.dart    # resultado do seletor/validação
        │   ├── marking_overlay.dart  # contrato de pintura das marcações
        │   ├── pdf_tool.dart         # enum PdfTool
        │   └── selection/
        │       ├── selection_markup.dart     # texto + geometria da seleção
        │       ├── click_sequence.dart       # contagem de cliques múltiplos
        │       └── text_selection_range.dart # linha/parágrafo por geometria
        └── presentation/
            ├── viewer_page.dart
            ├── pdf_render_view.dart
            ├── pdf_viewer_params.dart
            ├── pdf_viewer_key_handler.dart
            ├── pdf_engine_provider.dart
            ├── keyboard_zoom.dart    # atalhos Ctrl/Cmd + / - / 0
            ├── selection/
            │   ├── pdf_selection_controller.dart
            │   └── pdf_selection_menu.dart
            └── widgets/
                ├── floating_toolbar.dart
                ├── pdf_viewer_states.dart
                ├── toolbar_button.dart
                ├── toolbar_overlay.dart
                └── viewer_app_bar.dart
docs/                                 # esta documentação
test/                                 # testes de widget, domínio, engine e SQLite
packaging/linux/                      # AppRun, .desktop e ícone da AppImage
packaging/windows/detium.iss          # instalador Inno Setup por usuário
tool/build_appimage.sh                # build e empacotamento da AppImage
tool/build_and_copy_appimage.sh       # AppImage + cópia para <Área de trabalho>/build
tool/build_release.sh                 # APK + AppImage em build/dist e cópia para <Área de trabalho>/build
tool/build_windows.ps1                # build e instalador Windows em build\, em host Windows
tool/build_windows.bat                # atalho para build_windows.ps1
```

Dependências novas para o histórico: `sqflite_common_ffi` + `sqlite3` (banco no
desktop), `sqflite` (banco no Android/iOS), `path_provider` (diretório de suporte)
e `path` (junção de caminhos). O build Linux empacota `libsqlite3.so` junto do
bundle.

As anotações usam o mesmo `path_provider`/`path`, gravando JSON
(`<suporte>/annotations/annotations.json`) com `dart:convert`/`dart:io`. As marcações
seguem o mesmo padrão em `<suporte>/markings/markings.json`. As configurações usam
`<suporte>/settings/settings.json`. Detalhes em
[Anotações de texto](../doc_app/ux_annotations.md),
[Marcações de texto](../doc_app/ux_markings.md),
[Configurações](../doc_app/ux_settings.md) e nas implementações
([anotações](../doc_architecture/annotations.md),
[marcações](../doc_architecture/markings.md) e
[configurações](../doc_architecture/settings.md)).

Arquitetura feature-first: [Feature-first](../doc_architecture/feature_first.md).

## Documentação

- Tudo em Markdown, pensado para ser lido no GitHub (sem docsify).
- Links **relativos** (funcionam no repositório).
- Cada página começa com `[← Voltar ao índice]` apontando para o `README.md` da
  pasta correta.
- Páginas com escopo definido mas não implementado usam o aviso `> 🚧 Status:`.
- Novos registros de bugs vão em [Problemas](../Problemas.md).

## Problemas comuns

| Problema | Solução |
|---|---|
| CMake acusa diretório diferente após renomear a pasta | `flutter clean` e rodar de novo |
| `dart` resolve para o SDK do sistema | garantir `~/development/flutter/bin` no início do `PATH` |
| Android: `cmdline-tools` ausente / licenças | instalar cmdline-tools e aceitar licenças |
| Build antigo com arquivos removidos/renomeados | `flutter clean` |

Mais detalhes em [Problemas](../Problemas.md).

## Convenções

- Documentação em português; identificadores de código em inglês.
- Um `ChangeNotifier` por área de estado; widgets leem via provider.
- Toda operação de arquivo/rede deve ser assíncrona e não bloquear a UI.
- Antes de abrir PR: `flutter analyze` e `flutter test` limpos.
