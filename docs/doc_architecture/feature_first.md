[← Voltar ao índice](../README.md)

# Arquitetura Feature-first

> **Status:** 📝 guia de arquitetura — o código atual ainda está organizado por
> camadas; a migração é incremental.

## Por que Feature-first

Organizar por **funcionalidade** (e não por tipo de arquivo) mantém tudo o que uma
feature precisa — tela, estado, widgets e regras — junto. Isso reduz o custo de
mudar uma área do app, evita pastas gigantes de "widgets" soltos e facilita extrair
ou testar uma feature isoladamente.

## Estado atual (por camadas)

```
lib/
├── main.dart                 # runApp
├── myapp.dart                # MaterialApp / rotas
├── pages/                    # telas
│   └── pdf_viewer_page.dart
├── providers/                # injeção de estado
│   └── pdf_engine_provider.dart
├── render/                   # documento + renderização
│   ├── pdf_engine.dart
│   └── pdf_render_view.dart
├── tools/toolbar/            # widgets da barra flutuante
│   ├── floating_toolbar.dart
│   └── toolbar_button.dart
└── config/                   # enums/constantes
    └── pdf_config.dart
```

Essa organização funciona bem no tamanho atual (uma única feature: o visualizador),
mas tende a misturar responsabilidades quando Home, Configurações e Anotações
entrarem.

## Estrutura alvo (feature-first)

```
lib/
├── main.dart
├── app/                        # MaterialApp, tema, rotas
│   ├── app.dart
│   └── theme.dart
├── core/                       # compartilhado entre features
│   ├── widgets/
│   └── utils/
└── features/
    ├── viewer/
    │   ├── data/               # (se precisar) leitura/persistência
    │   ├── domain/             # PdfEngine, PdfTool, regras
    │   └── presentation/
    │       ├── viewer_page.dart
    │       ├── pdf_render_view.dart
    │       └── widgets/        # floating_toolbar, toolbar_button...
    ├── home/
    │   └── presentation/
    ├── settings/
    │   ├── domain/             # preferências
    │   └── presentation/
    └── annotations/
        ├── domain/
        └── presentation/
```

## Regras

- Uma feature só depende de `core/` e do próprio domínio — nunca importa a
  `presentation` de outra feature.
- `core/` não conhece features.
- Cada feature expõe um ponto de entrada de UI (ex.: `ViewerPage`) e mantém seu
  estado em um `ChangeNotifier`/provider próprio.
- O `PdfEngine` atual já é o embrião do domínio da feature `viewer`: não depende de
  widgets (só de `flutter/foundation`, `file_picker` e tipos do Syncfusion).
- Se virar biblioteca de renderização própria, esconder o Syncfusion atrás de uma
  interface (`PdfRenderer`) para não vazar tipos externos para a apresentação.

## Migração incremental

1. Criar `features/viewer/` e mover `render/` + `providers/` + `tools/toolbar/` +
   `pages/pdf_viewer_page.dart` para dentro dela, ajustando imports.
2. Criar `app/` com tema/rotas e mover `myapp.dart` para lá.
3. Ao criar Home e Configurações, já nascem como features próprias.
4. `config/` some quando `PdfTool` for para o domínio do viewer.

## Testes

- Hoje há testes de widget em `test/widget_test.dart` cobrindo o estado inicial e a
  barra flutuante.
- Regras da engine (`setTool`, limites de zoom, navegação) podem ser testadas em
  testes unitários sem UI.
