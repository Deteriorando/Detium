[← Voltar ao índice](../README.md)

# Adaptação para Mobile

> **Status:** ✅ base mobile aplicada e validada em aparelho Android real
> (moto g56 5G / Android 16) no leitor, na folha de anotações, nas configurações
> e na Home. O build `flutter build apk --debug` também é validado; execução em
> iOS ainda precisa de validação manual.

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
| Anotações | Painel lateral direito de 360 px | Folha inferior (`MobileAnnotationsOverlay`) com puxador centralizado, painel compacto e fechamento ao tocar fora |
| Configurações do visualizador | Mostra menu de contexto e rolagem com mouse | Oculta as duas seções específicas de desktop |
| Barra flutuante | Mesma pílula compartilhada, com scroll horizontal em telas estreitas | Compartilhada, respeitando a `SafeArea` inferior |
| Home e configurações | Conteúdo com barras de sistema tratadas pelo `Scaffold` | Corpo em `SafeArea` para não ficar atrás da barra de navegação; caminho interno do arquivo oculto nos recentes |
| Seleção/gestos | Cliques múltiplos, botão direito e atalhos | Long press e toque já tratados no `PdfSelectionController`/`pdfrx` |

## Testes

Testes que precisam simular o celular usam `setDebugAppPlatformFamily`:

```dart
setDebugAppPlatformFamily(AppPlatformFamily.mobile);
addTearDown(() => setDebugAppPlatformFamily(null));
```

Cobertura atual:

- `test/app_platform_test.dart` — detecção de plataforma e fábrica SQLite;
- `test/mobile_annotations_test.dart` — painel mobile, folha inferior (inclusive
  o leitor renderizando com a folha fechada), toque fora para fechar e injeção no
  `DetiumApp`;
- `test/settings_page_test.dart` — seções desktop ocultas no celular;
- `test/home_page_test.dart` — caminho interno oculto nos recentes do celular.

## Correções validadas no aparelho

- O leitor ficava com tela branca porque a camada de anotações mobile fechada
  retornava um `SizedBox.shrink()` não posicionado dentro do `Stack`, fazendo o
  corpo do leitor colapsar para tamanho zero. A camada fechada agora ocupa o
  espaço com `Positioned.fill`, assim o PDF aparece normalmente.
- O botão `X` da folha de anotações ficava sobreposto ao puxador em razão da
  largura reduzida do cabeçalho; o botão foi removido e o fechamento ocorre ao
  tocar fora da folha.
- Home, leitor e configurações passam a respeitar a `SafeArea` inferior para a
  barra de ferramentas e o conteúdo não encostarem na navegação do sistema.
- O cartão de recentes não exibe mais o caminho interno de cache do app no
  celular.

## Próximos pontos de atenção

- Validar a abertura de PDFs no iOS com o `file_picker`.
- Revisar a retenção de PDFs abertos pelo `file_picker`, que ficam no cache do
  app e podem ser removidos pelo sistema; o histórico precisa sobreviver a isso.
- Avaliar ajustes de altura/teclado na folha de anotações em telas menores e em
  modo paisagem.
