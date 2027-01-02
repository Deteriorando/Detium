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
│   │   ├── mobile_annotations_panel.dart
│   │   └── mobile_panel_sheet.dart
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
| Configurações gerais | Abas **Geral** e **Sobre**; na Geral aparecem aparência, **Busca automática de PDFs**, **Diretórios de pesquisa**, atalho do visualizador, **Atualizações**, depuração e restaurar padrões | Mesmas abas e seções, com **Busca automática de PDFs** (sem escolha de diretórios), **Atualizações** e **Sobre**; diretórios de pesquisa ficam ocultos |
| Configurações do visualizador | Mostra **Seleção avançada** (switch desligado por padrão; quando ligado exibe **Alças de seleção de texto** e oculta **Menu de contexto**), menu de contexto, rolagem com mouse e oculta as seções mobile | Oculta as seções específicas de desktop (inclusive o switch **Seleção avançada**, obrigatória no mobile) e mostra **Barra de pintura** (Esquerda/Direita, padrão Esquerda) e **Alças de seleção de texto** (Circular/Triangular/Quadrada) sempre |
| Barra flutuante | Mesma pílula compartilhada, com scroll horizontal em telas estreitas | Compartilhada, respeitando a `SafeArea` inferior; a barra de pintura aparece somente enquanto a ferramenta **Desenhar** está selecionada e some ao trocar de ferramenta ou desligar o desenho; fica vertical, flutuante, centralizada verticalmente no lado escolhido nas configurações (esquerdo por padrão), com rolagem vertical limitada, sem crescer em altura e mantendo o mesmo tamanho ao alternar entre lápis e borracha |
| Home e configurações | Conteúdo com barras de sistema tratadas pelo `Scaffold`; seções verticais com fileiras horizontais de cartões | Corpo em `SafeArea`; caminho interno oculto nos cartões/recentes; mesmas seções verticais e fileiras horizontais adaptadas à largura |
| Descoberta de PDFs | Busca manual nos diretórios cadastrados e busca automática opcional (`autoPdfSearchEnabled`) nas pastas configuradas | Disponível no Android via busca automática opcional sobre `/storage/emulated/0`, com permissão de armazenamento (`PdfSearchCoordinator`/`PdfAccess`); também oferece busca manual, avisos/botões de permissão e oculta a escolha de diretórios |
| Seleção/gestos | Cliques múltiplos, botão direito e atalhos; por padrão (Seleção avançada desligada), menu amplo e alças no desenho padrão do pdfrx (`buildSelectionHandle: null`). Com a **Seleção avançada** ligada, usa o mesmo comportamento do celular: no toque o pdfrx desenha/arrasta as alças nativas com o formato configurado; com mouse, caneta ou seleção por teclado, a sobreposição compartilhada `PdfSelectionHandleOverlay` desenha as mesmas alças e atualiza a seleção via `setTextSelectionPointRange` | Seleção avançada sempre obrigatória: alças circulares (padrão), triangulares ou quadradas configuráveis; menu de contexto em caixa compacta somente com ícones (copiar, marcar, selecionar tudo e três pontinhos), posicionado acima da seleção, abaixo quando falta espaço ou no meio da área visível em seleções grandes, e oculto enquanto as alças são arrastadas |

## Testes

Testes que precisam simular o celular usam `setDebugAppPlatformFamily`:

```dart
setDebugAppPlatformFamily(AppPlatformFamily.mobile);
addTearDown(() => setDebugAppPlatformFamily(null));
```

Cobertura atual:

- `test/core/app_platform_test.dart` — detecção de plataforma e fábrica SQLite;
- `test/core/app_capabilities_test.dart` — `supportsPdfDiscovery` habilitado em
  Android, Linux e Windows e fábrica nula em iOS/macOS;
- `test/mobile/mobile_annotations_test.dart` — painel mobile, folha inferior
  (inclusive o leitor renderizando com a folha fechada), toque fora para fechar
  e injeção no `DetiumApp`;
- `test/features/settings/settings_page_test.dart` — seções desktop ocultas no
  celular, switch **Seleção avançada** e alças de seleção exibidos/ligados no
  desktop, lado da barra de pintura, aba **Sobre** e busca automática/permissão
  no mobile;
- `test/features/home/home_page_test.dart` — caminho interno oculto nos recentes
  do celular e estados da descoberta no Android (busca automática, permissão e
  controles);
- `test/features/viewer/pdf_viewer_params_test.dart` — `buildSelectionHandle`
  nulo no comportamento padrão e preenchido com a seleção avançada;
- `test/features/viewer/pdf_selection_handles_test.dart` — posicionamento,
  formato e arraste da sobreposição de alças fora do toque;
- `test/features/viewer/selection_behavior_test.dart` — resolução do
  `PdfSelectionBehavior` no desktop e seleção avançada forçada no mobile.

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
- O iOS e o macOS seguem sem descoberta de PDFs (`supportsPdfDiscovery` é falso);
  uma adaptação futura para iOS deverá usar os mecanismos próprios de acesso a
  documentos da plataforma e continuar centralizada nessa capacidade.
- A busca automática no Android usa acesso ao armazenamento compartilhado e está
  sujeita às políticas de permissão de cada versão do Android; a distribuição
  prevista é por APK fora da loja.
