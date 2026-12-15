[← Voltar ao índice](../README.md)

# Guia de desenvolvimento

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
flutter run -d linux            # desktop
flutter run -d chrome           # web
flutter run -d <device>         # Android/iOS

flutter analyze                 # análise estática
flutter test                    # testes
flutter build linux --release
flutter build web --release
```

## Estrutura

```text
lib/
├── main.dart                         # runApp(const DetiumApp())
├── app/
│   └── app.dart                      # MaterialApp (DetiumApp)
└── features/
    └── viewer/
        ├── data/pdf_blob*.dart       # blob URL na web (stub nas demais)
        ├── domain/
        │   ├── pdf_engine.dart       # PdfEngine (ChangeNotifier)
        │   └── pdf_tool.dart         # enum PdfTool
        └── presentation/
            ├── viewer_page.dart
            ├── pdf_render_view.dart
            ├── pdf_engine_provider.dart
            └── widgets/
                ├── floating_toolbar.dart
                └── toolbar_button.dart
docs/                                 # esta documentação
test/                                 # testes de widget e da engine
```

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
| Build web antigo com assets errados | `flutter clean` |

Mais detalhes em [Problemas](../Problemas.md).

## Convenções

- Documentação em português; identificadores de código em inglês.
- Um `ChangeNotifier` por área de estado; widgets leem via provider.
- Toda operação de arquivo/rede deve ser assíncrona e não bloquear a UI.
- Antes de abrir PR: `flutter analyze` e `flutter test` limpos.
