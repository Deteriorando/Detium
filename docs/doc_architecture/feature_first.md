[← Voltar ao índice](../README.md)

# Arquitetura Feature-first

> **Status:** ✅ estrutura aplicada — a feature `viewer` já vive em `lib/features/viewer/`.

## Por que Feature-first

Organizar por **funcionalidade** (e não por tipo de arquivo) mantém tudo o que uma
feature precisa — tela, estado, widgets e regras — junto. Isso reduz o custo de
mudar uma área do app, evita pastas gigantes de "widgets" soltos e facilita extrair
ou testar uma feature isoladamente.

## Estrutura atual

```
lib/
├── main.dart                         # runApp(const DetiumApp())
├── app/                              # camada de aplicação
│   └── app.dart                      # MaterialApp (DetiumApp)
└── features/
    └── viewer/
        ├── data/                     # integração com plataforma
        │   ├── pdf_blob.dart         # export condicional
        │   ├── pdf_blob_stub.dart    # desktop/mobile: sem blob URL
        │   └── pdf_blob_web.dart     # web: cria/revoga Blob URL
        ├── domain/                   # regras, sem dependência de widgets
        │   ├── pdf_engine.dart       # PdfEngine (ChangeNotifier)
        │   └── pdf_tool.dart         # enum PdfTool
        └── presentation/             # UI da feature
            ├── viewer_page.dart
            ├── pdf_render_view.dart
            ├── pdf_engine_provider.dart
            └── widgets/
                ├── floating_toolbar.dart
                └── toolbar_button.dart
```

O `PdfEngine` não importa widgets: depende apenas de `foundation`, `file_picker`,
tipos do `pdfrx` e do helper `data/pdf_blob`. A apresentação lê/escuta a engine
pelo `PdfEngineProvider` (`of` assina; `read` lê sem assinar).

## Regras

- Uma feature só depende de `core/` (quando existir) e do próprio domínio — nunca
  importa a `presentation` de outra feature.
- `core/` não conhece features.
- Cada feature expõe um ponto de entrada de UI (ex.: `PdfViewerPage`) e mantém seu
  estado em um `ChangeNotifier`/provider próprio.
- Se o renderizador for trocado de novo (ou virar próprio), esconder a biblioteca
  atrás de uma interface (`PdfRenderer`) no domínio para não vazar tipos externos.

## Próximas features

Quando Home, Configurações e Anotações forem criadas, devem nascer como:

```
features/
├── viewer/       # já existe
├── home/
│   └── presentation/
├── settings/
│   ├── domain/
│   └── presentation/
└── annotations/
    ├── domain/
    └── presentation/
```

## Testes

- `test/widget_test.dart`: estado inicial do app e barra flutuante reagindo à engine.
- `test/pdf_engine_test.dart`: estado inicial, troca de ferramenta, throttle de zoom,
  revisão do documento e segurança das ações sem documento.
- Regras de negócio novas devem entrar como testes unitários da engine, sem UI.
