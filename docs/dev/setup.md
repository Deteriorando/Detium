[← Voltar ao índice](../README.md)

# Guia de desenvolvimento

## Pré-requisitos

| Ferramenta | Versão usada | Observação |
|---|---|---|
| Flutter | 3.50+ (stable) | inclui o Dart 3.14 |
| Dart | 3.14+ | vem com o Flutter |
| Android SDK | 36.1 | necessário apenas para Android |
| Linux toolchain | `clang`, `cmake`, `ninja`, GTK 3 | necessário para desktop Linux |

Confira o ambiente com `flutter doctor`. Todos os itens devem estar verdes para a
plataforma que você vai usar.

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

```
lib/
├── main.dart                 # runApp
├── myapp.dart                # MaterialApp e rotas
├── pages/                    # telas
├── providers/                # PdfEngineProvider
├── render/                   # PdfEngine + PdfRenderView
├── tools/toolbar/            # barra flutuante
└── config/
docs/                         # esta documentação
test/                         # testes de widget
```

Arquitetura e plano de migração: [Feature-first](../doc_architecture/feature_first.md).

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
