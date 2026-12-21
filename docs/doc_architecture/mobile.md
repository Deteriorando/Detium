[← Voltar ao índice](../README.md)

# Adaptação para Mobile

> **Status:** ✅ base mobile aplicada — detecção de plataforma, SQLite nativo,
> painel de anotações em folha inferior e configurações adaptadas. O build
> `flutter build apk --debug` foi validado; execução em aparelho Android/iOS ainda
> precisa de validação manual.

O Detium mantém **um único código-base** para desktop e celular. A regra é:
primeiro tentar adaptar o componente compartilhado; só criar código específico de
celular quando o layout ou a interação divergirem de verdade.

## Estrutura

```text
lib/
├── core/platform/app_platform.dart     # isMobilePlatform / isDesktopPlatform
├── mobile/                             # exclusivo para Android/iOS
│   ├── annotations/
│   │   ├── mobile_annotations_overlay.dart
│   │   └── mobile_annotations_panel.dart
│   └── platform/
│       └── mobile_database_factory.dart
├── features/                           # domínio, controllers e UI compartilhada
└── app/                                # composição compartilhada
```

Regras da pasta `mobile/`:

- Só entra apresentação ou adaptador de plataforma específico de celular.
- Domínio, controllers, repositórios e regras continuam em `features/` ou `core/`.
- Componentes mobile reutilizam peças compartilhadas sempre que possível (ex.:
  `AnnotationsList` é compartilhado por `AnnotationsPanel` e
  `MobileAnnotationsPanel`).
- A escolha entre a versão desktop e mobile fica centralizada em um ponto
  adaptativo, usando `isMobilePlatform`, sem espalhar `Platform.isAndroid` na UI.

## O que está adaptado hoje

| Área | Desktop | Mobile |
|---|---|---|
| Persistência | `sqflite_common_ffi` | `sqflite` via `createMobileDatabaseFactory()` |
| Anotações | Painel lateral direito de 360 px | Folha inferior (`MobileAnnotationsOverlay`) com painel compacto e botão de fechar |
| Configurações do visualizador | Mostra menu de contexto e rolagem com mouse | Oculta as duas seções específicas de desktop |
| Barra flutuante | Mesma pílula compartilhada, com scroll horizontal em telas estreitas | Compartilhada |
| Seleção/gestos | Cliques múltiplos, botão direito e atalhos | Long press e toque já tratados no `PdfSelectionController`/`pdfrx` |

## Testes

Testes que precisam simular o celular usam `setDebugAppPlatformFamily`:

```dart
setDebugAppPlatformFamily(AppPlatformFamily.mobile);
addTearDown(() => setDebugAppPlatformFamily(null));
```

Cobertura atual:

- `test/app_platform_test.dart` — detecção de plataforma e fábrica SQLite;
- `test/mobile_annotations_test.dart` — painel mobile, folha inferior e injeção no
  `DetiumApp`;
- `test/settings_page_test.dart` — seções desktop ocultas no celular.

## Próximos pontos de atenção

- Validar a abertura de PDFs no Android/iOS com o `file_picker` e o histórico
  guardando caminhos que sobrevivam à limpeza de cache do sistema.
- Testar build e execução em aparelho real após adicionar o plugin `sqflite`.
- Avaliar ajustes de altura/teclado/`SafeArea` na folha de anotações em telas
  menores e em modo paisagem.
