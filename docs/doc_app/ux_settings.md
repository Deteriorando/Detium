[← Voltar ao índice](../README.md)

# Módulo de Configurações

> **Status:** ✅ implementado no desktop Linux; mobile em validação.

O Detium tem **duas telas de configuração separadas**:

1. **Configurações** (gerais do app) — aberta pelo ícone de engrenagem na
   AppBar da Home.
2. **Configurações do visualizador** — aberta pelo botão de engrenagem na
   AppBar do próprio leitor ou pelo atalho **Configurações do visualizador** na
   tela geral.

Todas as alterações são aplicadas na hora e persistidas no mesmo arquivo:
`<suporte do app>/settings/settings.json`.

## Tela Configurações (app)

Preferências gerais do aplicativo:

- **Aparência → Tema:** `Sistema`, `Claro` ou `Escuro`, usando o `ThemeMode` do
  Material. O modo `Sistema` acompanha a configuração do sistema operacional.
- **Aparência → Cor de destaque:** azul, verde, roxo, laranja ou verde-água. A
  cor é usada como semente do `ColorScheme` do Material e tinge botões, chips,
  AppBars e demais componentes.
- **Visualizador:** atalho que abre a tela separada de configurações do leitor.
- **Restaurar padrões:** devolve todas as preferências (inclusive as do
  visualizador) ao padrão de fábrica.

## Tela Configurações do visualizador

Ponto de entrada para as customizações do leitor de PDF. As opções já
funcionais são:

- **Iniciar com seleção de texto:** abre cada documento com a ferramenta de
  seleção ativa, em vez de mover a página.
- **Abrir painel de anotações:** mostra o painel lateral de anotações assim que
  o PDF carrega.
- **Menu de contexto:** escolha entre **Segue o PDF** (o menu acompanha o
  trecho selecionado ao rolar ou mover o documento e pode sair da área visível
  junto com ele, sem ficar preso nas bordas ou na toolbar) e **Fixo na tela**
  (o menu permanece no mesmo ponto da tela, ignorando arrastos, e só fecha com
  clique fora, ação escolhida ou `Esc`). O padrão é **Fixo na tela**; a
  alteração vale na hora para o leitor aberto e fica persistida.
- **Rolagem com o mouse:** a roda do mouse no leitor usa animação física suave;
  o slider **Distância por rolagem** ajusta de 10% a 100% (padrão 40%) o quanto a
  página avança a cada evento da roda. A velocidade efetiva usa escala de 3×
  sobre o padrão do pdfrx, então o padrão de 40% é cerca de 6 vezes mais rápido
  que o padrão do pdfrx e 100% chega a 15×. A alteração vale na hora para o
  leitor aberto e fica persistida.
- **Cor do marca-texto:** amarelo, verde, azul ou rosa. A cor escolhida é usada
  nas novas marcações livres e nas marcações criadas junto com anotações.

A seção **Personalização avançada** lista os recursos planejados para esta tela
— modo escuro verdadeiro no PDF, layout/navegação, lupa/réguas e atalhos
personalizados — e indica que ainda não estão disponíveis.

## Persistência e integração

- **Arquivo:** `<suporte do app>/settings/settings.json`, com `version` e o
  objeto `settings`. No Linux, fica em `~/.local/share/<app>/settings/`.
- **Tolerância:** campos ausentes ou inválidos caem nos padrões (`light`,
  `blue`, marca-texto `yellow`, menu de contexto `fixedOnScreen`, switches
  desligados).
- **Tema:** `DetiumApp` escuta o `SettingsController` e reconstrói o
  `MaterialApp` com `theme`, `darkTheme` e `themeMode` derivados das
  preferências.
- **Visualizador:** as opções de abertura são passadas ao `PdfViewerPage`, o
  botão `viewer-settings` da AppBar do leitor abre a tela separada, a cor do
  marca-texto é convertida para `MarkingColor` no `app/`, e o posicionamento do
  menu de contexto é espelhado em um `ValueNotifier<bool>` injetado no leitor
  (atualizado na hora sem recarregar o PDF).
- **Injeção em testes:** `DetiumApp(settings: ...)` aceita um
  `SettingsController` alternativo.

## Modo de depuração e painel de desempenho

A seção **Depuração** da tela geral fica desligada por padrão:

- **Modo de depuração:** quando ativo, o visualizador exibe um card flutuante
  logo abaixo da AppBar, sempre aberto enquanto a opção estiver ligada. O card
  pode ser arrastado pela tela, ficando limitado pela AppBar, pelas bordas e
  pelo painel de anotações quando ele está aberto; fora do card os cliques
  continuam chegando ao PDF.
- **Atualizar a cada:** intervalo de coleta das métricas — 0,5 s, 1 s (padrão),
  2 s ou 5 s.
- **Métricas exibidas:** cada informação pode ser ligada/desligada
  individualmente — **FPS**, **Carregamento de páginas** (ms), **Memória RAM** e
  **Armazenamento do livro** (tamanho do PDF aberto).

O painel usa os valores persistidos em `settings.json` (`debugEnabled`,
`debugRefreshIntervalMs`, `debugShowFps`, `debugShowPageLoad`,
`debugShowMemory`, `debugShowStorage`) e se atualiza no intervalo escolhido.

### Componentes e arquivos

| Componente | Arquivo | Responsabilidade |
|---|---|---|
| Modelo de preferências | [`lib/features/settings/domain/app_settings.dart`](../../lib/features/settings/domain/app_settings.dart) | `AppSettings`, enums de tema, cor de destaque, cor do marca-texto e posição do menu de contexto, com JSON tolerante |
| Controlador | [`lib/features/settings/domain/settings_controller.dart`](../../lib/features/settings/domain/settings_controller.dart) | Estado observável, alterações imediatas e gravações encadeadas |
| Repositório | [`lib/features/settings/data/json_settings_repository.dart`](../../lib/features/settings/data/json_settings_repository.dart) | Leitura/gravação de `settings.json` |
| Tela geral | [`lib/features/settings/presentation/settings_page.dart`](../../lib/features/settings/presentation/settings_page.dart) | AppBar **Configurações** e conteúdo geral do app |
| Tela do visualizador | [`lib/features/settings/presentation/viewer_settings_page.dart`](../../lib/features/settings/presentation/viewer_settings_page.dart) | AppBar **Configurações do visualizador** e conteúdo do leitor |
| Conteúdo do app | [`lib/features/settings/presentation/widgets/app_settings_view.dart`](../../lib/features/settings/presentation/widgets/app_settings_view.dart) | Tema, cor de destaque, atalho para o visualizador e restauração dos padrões |
| Conteúdo do visualizador | [`lib/features/settings/presentation/widgets/viewer_settings_view.dart`](../../lib/features/settings/presentation/widgets/viewer_settings_view.dart) | Opções de abertura, posição do menu de contexto, slider de rolagem do mouse, cor do marca-texto e lista de recursos futuros |

## Sobre e doações (planejado)

A documentação de produto original também previa seções de **Sobre** e
**Doações** (cards do desenvolvedor, links e QR Code Pix no desktop). Essas
seções ainda não fazem parte das telas implementadas.
