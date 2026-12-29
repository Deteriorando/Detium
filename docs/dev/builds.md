[← Voltar ao índice](../README.md)

# Builds e GitHub Actions

Este guia explica como gerar os instaladores do Detium **no seu computador** e
como gerar os mesmos arquivos **manualmente pelo GitHub Actions**, sem precisar
configurar tudo em uma máquina local.

## Resumo

| Plataforma | Onde compilar | Comando local | Artefato gerado | Workflow |
|---|---|---|---|---|
| Android | Linux, Windows ou macOS com Android SDK | `flutter build apk --release` | `Detium-<versão>.apk` | `.github/workflows/android.yml` |
| Linux x86_64 | Linux x86_64 | `./tool/build_appimage.sh` | `Detium-<versão>-x86_64.AppImage` | `.github/workflows/linux.yml` |
| Windows x64 | Windows | `.\tool\build_windows.ps1` | `Detium-<versão>-windows-setup.exe` | `.github/workflows/windows.yml` |
| iOS | macOS com Xcode | `flutter build ios --release` | `Runner.app` (requer assinatura Apple) | sem workflow |

A versão dos arquivos vem de `pubspec.yaml`. Por exemplo, `version: 0.8.0+2`
gera arquivos com `0.8.0` no nome; o `+2` é o número de build usado pelo Android
(`versionCode`) e pelo Windows. Ao publicar uma atualização, aumente os dois
quando necessário (`version: 0.8.1+3`, por exemplo).

## 1. Build local

### Linux (AppImage x86_64)

Pré-requisitos:

- host Linux **x86_64**;
- Flutter 3.50+ e `flutter doctor` sem erros para Linux;
- `clang`, `cmake`, `ninja-build`, `pkg-config`, `libgtk-3-dev`, `liblzma-dev`
  e `libnotify-dev`;
- `curl` ou `wget` para baixar o `appimagetool` na primeira execução.

No Ubuntu/Debian:

```bash
sudo apt-get install clang cmake ninja-build pkg-config \
  libgtk-3-dev liblzma-dev libnotify-dev
```

Gere o bundle e a AppImage:

```bash
flutter pub get
flutter build linux --release
./tool/build_appimage.sh
```

O script `tool/build_appimage.sh` já roda `flutter build linux --release` quando
não recebe `--skip-build`. Saídas:

- bundle sem empacotamento: `build/linux/x64/release/bundle/`;
- AppImage versionada: `build/Detium-<versão>-x86_64.AppImage`;
- AppDir intermediário: `build/appimage/Detium.AppDir/`.

Opções úteis:

```bash
./tool/build_appimage.sh --skip-build          # reaproveita o último bundle
./tool/build_appimage.sh -o /tmp/Detium.AppImage
```

O `appimagetool` e o runtime type2 são baixados para `~/.cache/detium/`. A
AppImage usa glibc do sistema de build; por isso o workflow do GitHub Actions
roda em `ubuntu-24.04`, a mesma base documentada em
[Guia de desenvolvimento](setup.md). Em sistemas sem FUSE 2, execute com
`--appimage-extract-and-run`.

O script `./tool/build_release.sh` gera APK e AppImage juntos em `build/dist` e
copia para a Área de trabalho; use `--no-copy` para deixar apenas em
`build/dist`.

### Android (APK)

Pré-requisitos:

- Flutter 3.50+ com o Android SDK configurado (`flutter doctor -v`);
- JDK 17;
- licenças do Android aceitas:

```bash
flutter doctor --android-licenses
```

Gere o APK universal de release:

```bash
flutter pub get
flutter build apk --release
```

O arquivo fica em `build/app/outputs/flutter-apk/app-release.apk`. Para gerar
já com o nome usado na distribuição, rode na raiz do projeto:

```bash
mkdir -p build/dist
cp build/app/outputs/flutter-apk/app-release.apk build/dist/Detium-0.8.0.apk
```

Ou use `./tool/build_release.sh --skip-appimage --no-copy`, que cria
`build/dist/Detium-<versão>.apk`.

#### Assinatura Android (keystore)

O Gradle lê a keystore de release nesta ordem:

1. `android/key.properties` (build local; arquivo ignorado pelo Git);
2. variáveis de ambiente `ANDROID_KEYSTORE_PATH`,
   `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` e `ANDROID_KEY_PASSWORD`
   (usadas pelo GitHub Actions);
3. se nada estiver configurado, usa a chave de debug apenas como fallback para
   desenvolvimento.

Gere a keystore fora do repositório (se ainda não tiver uma):

```bash
mkdir -p ~/keys
keytool -genkeypair -v \
  -keystore ~/keys/detium-release.jks \
  -alias detium \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000
```

Crie `android/key.properties` apontando para o caminho absoluto do arquivo:

```properties
storePassword=SUA_SENHA
keyPassword=SUA_SENHA
keyAlias=detium
storeFile=/home/seu-usuario/keys/detium-release.jks
```

No Windows, use barras normais no caminho, por exemplo
`C:/Users/SeuUsuario/keys/detium-release.jks`. Nunca envie a keystore, o
`key.properties` ou as senhas para o repositório; guarde um backup seguro,
porque sem a mesma chave não é possível atualizar instalações existentes.

No GitHub, cadastre em **Settings → Secrets and variables → Actions**:

- `ANDROID_KEYSTORE_BASE64`: a keystore codificada em Base64;
- `ANDROID_KEYSTORE_PASSWORD`: senha da keystore;
- `ANDROID_KEY_ALIAS`: alias criado no `keytool` (ex.: `detium`);
- `ANDROID_KEY_PASSWORD`: senha da chave.

Para gerar o Base64:

```bash
# Linux
base64 -w0 ~/keys/detium-release.jks

# macOS
base64 -i ~/keys/detium-release.jks | tr -d '\n'
```

```powershell
# Windows PowerShell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$HOME\keys\detium-release.jks"))
```

O workflow `android.yml` valida os quatro secrets, decodifica a keystore em
`$RUNNER_TEMP` e define `ANDROID_KEYSTORE_PATH` antes de rodar
`flutter build apk --release`. Se algum secret faltar, o build falha com uma
mensagem clara em vez de gerar um APK assinado com debug.

Para conferir a assinatura do APK gerado localmente:

```bash
keytool -list -v -keystore ~/keys/detium-release.jks -alias detium

$ANDROID_HOME/build-tools/$(ls "$ANDROID_HOME/build-tools" | sort -V | tail -1)/apksigner \
  verify --print-certs build/app/outputs/flutter-apk/app-release.apk
```

O SHA-256 do certificado do APK precisa ser o mesmo entre versões para a
atualização automática ser aceita. Lembre também de aumentar o build number no
`pubspec.yaml` (ex.: `version: 0.8.1+3`).

### Windows (instalador x64)

O Flutter **não faz cross-compile** de Windows a partir do Linux. O build
precisa rodar em um host Windows com:

- Flutter 3.50+ e o toolchain Windows aprovado no `flutter doctor`
  (Visual Studio com o workload **Desenvolvimento para desktop com C++**);
- Inno Setup 6.3 ou superior, com a tradução `BrazilianPortuguese.isl`.

No PowerShell, na raiz do projeto:

```powershell
.\tool\build_windows.ps1
```

O script roda `flutter pub get`, `flutter build windows --release` e compila
`packaging\windows\detium.iss`, gerando
`build\dist\Detium-<versão>-windows-setup.exe`. Opções:

```powershell
.\tool\build_windows.ps1 -SkipBuild
.\tool\build_windows.ps1 -OutputDir C:\entrega
.\tool\build_windows.ps1 -Iscc "C:\Program Files (x86)\Inno Setup 6\ISCC.exe"
```

O instalador não é assinado digitalmente por padrão; o Windows SmartScreen pode
exibir um aviso. Para distribuir sem esse aviso, é preciso configurar um
certificado de code signing.

### iOS (observação)

O projeto tem a pasta `ios/`, mas não há workflow de build para iOS. Compilar
para iOS exige macOS com Xcode e, para distribuir, certificados e perfis da
Apple. Para apenas validar a compilação em um Mac:

```bash
flutter build ios --release --no-codesign
```

O recurso de atualização automática do Detium não é suportado no iOS.

## 2. GitHub Actions: gerar o build manualmente

### Como o Actions funciona neste projeto

Cada arquivo em `.github/workflows/` é um **workflow**. Ele descreve:

- **quando roda** (`on`): neste projeto, `workflow_dispatch` (botão manual
  **Run workflow**) e `push` de tags que começam com `v`;
- **onde roda** (`runs-on`): uma máquina temporária do GitHub, chamada runner;
- **o que faz** (`steps`): checkout do código, instalação do Flutter e
  ferramentas, build e publicação de **artifacts** (arquivos anexados à
  execução).

Um artifact do Actions **não é uma release do GitHub**. Ele aparece na página da
execução, fica disponível por tempo limitado (90 dias por padrão) e não é
usado pelo atualizador automático do app. A publicação de uma release é feita à
parte, como mostrado mais adiante.

Workflows disponíveis:

| Workflow | Nome na aba Actions | Artifact | Arquivos dentro do artifact |
|---|---|---|---|
| `android.yml` | **Build Android APK** | `Detium-<versão>-android` | `Detium-<versão>.apk`, `SHA256SUMS-android.txt` |
| `linux.yml` | **Build Linux AppImage** | `Detium-<versão>-linux` | `Detium-<versão>-x86_64.AppImage`, `SHA256SUMS-linux.txt` |
| `windows.yml` | **Build Windows installer** | `Detium-<versão>-windows` | `Detium-<versão>-windows-setup.exe`, `SHA256SUMS-windows.txt` |

Todos usam Flutter `3.50.3` (stable), leem a versão de `pubspec.yaml`, geram o
SHA-256 e publicam o artifact com `if-no-files-found: error`.

### Passo 1: enviar o código para o GitHub

O GitHub Actions executa o código que está no repositório remoto, não o seu
commit local. Faça commit e envie a branch:

```bash
git add .
git commit -m "docs: adiciona guia de builds"
git push origin main
```

Se o workflow for novo e ainda não aparecer na aba **Actions**, confirme que o
arquivo está na branch padrão (`main`) e que o push foi feito.

### Passo 2: rodar um workflow na mão

1. Abra o repositório no GitHub.
2. Clique na aba **Actions**.
3. Na coluna da esquerda, escolha o workflow desejado
   (**Build Android APK**, **Build Linux AppImage** ou
   **Build Windows installer**).
4. Clique em **Run workflow**, no canto direito do banner.
5. Selecione a branch (`main`) e confirme em **Run workflow**.
6. Aguarde o ícone ficar verde. Clique na execução para ver o log de cada
   passo.
7. No fim da página da execução, em **Artifacts**, baixe o `.zip` do artifact.

Você pode rodar os três workflows separadamente ou em paralelo: cada um usa um
runner próprio. O runner Windows costuma demorar mais que o Linux e o Android.

Com a CLI do GitHub (`gh`) instalada e autenticada (`gh auth login`):

```bash
gh workflow run android.yml
gh workflow run linux.yml
gh workflow run windows.yml

gh run list --limit 5
gh run watch <id-da-execucao>
gh run download <id-da-execucao> -D build/actions
```

O `gh run download` cria uma pasta com o nome de cada artifact dentro de
`build/actions`, por exemplo
`build/actions/Detium-0.8.0-android/Detium-0.8.0.apk`.

### Passo 3: rodar por tag (opcional)

Os três workflows também disparam quando uma tag `v*` é enviada:

```bash
git tag -a v0.8.0 -m "Detium 0.8.0"
git push origin v0.8.0
```

Isso inicia os três builds de uma vez. Boas práticas:

- a tag deve corresponder à versão em `pubspec.yaml` (`v0.8.0` para
  `version: 0.8.0+...`);
- não reutilize uma tag já publicada; crie uma nova versão no `pubspec.yaml` e
  uma nova tag;
- se precisar apagar uma tag enviada por engano:
  `git push origin :refs/tags/v0.8.0` e `git tag -d v0.8.0`.

O push da tag só dispara os builds. Ele **não cria automaticamente uma release**
no GitHub; a release é publicada manualmente no passo 5.

## 3. Publicar uma release para o atualizador do app

O Detium consulta
`https://api.github.com/repos/Deteriorando/Detium/releases/latest` e procura,
entre os arquivos anexados à última release **publicada e que não seja
pré-release**, um nome que corresponda à plataforma:

- Android: `Detium-<versão>.apk`;
- Linux: `Detium-<versão>-x86_64.AppImage`;
- Windows: `Detium-<versão>-windows-setup.exe`.

Por isso, os nomes dos arquivos precisam ser mantidos exatamente assim e a
release precisa ser pública (o cliente não envia token). O GitHub calcula
automaticamente o `digest` SHA-256 de cada arquivo anexado à release, que o app
usa para conferir o download.

### Pela interface web

1. Baixe os artifacts desejados na execução do Actions e descompacte os `.zip`.
2. No repositório, abra **Releases** e clique em **Draft a new release**.
3. Escolha ou crie a tag (por exemplo, `v0.8.0`) e dê um título.
4. Cole as notas de versão (pode usar o arquivo em `docs/release-notes/`).
5. Anexe os arquivos na seção **Attach binaries**:
   - `Detium-0.8.0.apk`;
   - `Detium-0.8.0-x86_64.AppImage`;
   - `Detium-0.8.0-windows-setup.exe`.

   Os arquivos `SHA256SUMS-*.txt` são opcionais na release; servem para
   conferência manual.
6. Marque **Set as the latest release** (não marque como pré-release) e clique
   em **Publish release**.

### Pela CLI `gh`

Baixe os artifacts e anexe-os a uma release:

```bash
gh run download <id-da-execucao> -D build/actions

gh release create v0.8.0 \
  build/actions/Detium-0.8.0-android/Detium-0.8.0.apk \
  build/actions/Detium-0.8.0-linux/Detium-0.8.0-x86_64.AppImage \
  build/actions/Detium-0.8.0-windows/Detium-0.8.0-windows-setup.exe \
  --title "Detium 0.8.0" \
  --notes-file docs/release-notes/0.8.0.md
```

Se quiser revisar antes de publicar, use `--draft`. Para anexar arquivos a uma
release que já existe:

```bash
gh release upload v0.8.0 caminho/do/arquivo
```

Atenção: criar a release com a tag `v0.8.0` também pode disparar os workflows de
tag se ela ainda não existir; nesse caso, espere os builds terminarem e depois
faça upload dos arquivos na release (ou crie antes como rascunho).

## 4. Conferir os arquivos baixados

Os artifacts baixados do GitHub vêm dentro de um `.zip` e podem perder a
permissão de execução no Linux. Confira o SHA-256 antes de instalar:

```bash
# Linux
cd build/actions/Detium-0.8.0-linux
sha256sum -c SHA256SUMS-linux.txt
chmod +x Detium-0.8.0-x86_64.AppImage
./Detium-0.8.0-x86_64.AppImage

# Android (com aparelho conectado e depuração USB ativa)
adb install -r ../Detium-0.8.0-android/Detium-0.8.0.apk
```

```powershell
# Windows
cd build\actions\Detium-0.8.0-windows
Get-FileHash -Algorithm SHA256 .\Detium-0.8.0-windows-setup.exe
```

No Windows, execute o instalador baixado; se o SmartScreen avisar, clique em
**Mais informações → Executar assim mesmo**. No Android, o APK gerado pelo
workflow é assinado com a keystore configurada nos secrets; se você gerou
localmente sem `android/key.properties`, ele terá o fallback de debug. O
aparelho pode pedir para permitir instalação de apps desconhecidos.

## 5. Problemas comuns

| Problema | Causa / solução |
|---|---|
| Workflow não aparece na aba Actions | O arquivo precisa estar na branch padrão; faça commit e push antes. |
| Botão **Run workflow** não aparece | O workflow não tem `workflow_dispatch` ou ainda não está na branch padrão. |
| Build Android falha por licença/SDK | Rode `flutter doctor --android-licenses` localmente; no Actions o workflow já aceita as licenças. Confira também se o Android SDK tem o platform exigido por `compileSdk` em `android/app/build.gradle.kts`. |
| Build Android falha pedindo secrets | Cadastre `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` e `ANDROID_KEY_PASSWORD` em **Settings → Secrets and variables → Actions**. |
| AppImage não gera no Linux | Confirme host x86_64, dependências (`libnotify-dev`, GTK 3 etc.) e acesso à internet para baixar `appimagetool`. |
| Erro de glibc em Linux mais antigo | A AppImage é gerada em Ubuntu 24.04; para compatibilidade com distros mais antigas, gere em uma base mais antiga. |
| Atualização Android recusa o APK | Assinatura diferente da versão instalada. Use uma keystore de release fixa e aumente o `versionCode` (`+N` em `pubspec.yaml`). |
| Atualização não encontra a versão | A release precisa estar publicada (não rascunho nem pré-release), ser a mais recente e ter o arquivo com o nome esperado. |
| Windows SmartScreen reclama do instalador | O instalador não é assinado digitalmente por padrão; é preciso configurar um certificado de code signing. |
