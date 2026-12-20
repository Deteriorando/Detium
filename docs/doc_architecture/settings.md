[← Voltar ao índice](../README.md)

# Configurações — implementação

> **Status:** ✅ implementado no desktop Linux; mobile em validação.

A feature `settings` segue o padrão feature-first (`domain/`, `data/` e
`presentation/`) e não depende de widgets nas regras nem do domínio de outras
features.

## Domínio

`lib/features/settings/domain/app_settings.dart` define:

- `AppThemeMode { system, light, dark }` — mapeado para `ThemeMode` no app.
- `AppAccentColor` — ARGB + rótulo da cor de destaque usada como semente do
  `ColorScheme`.
- `ViewerHighlightColor` — ARGB + rótulo da cor padrão do marca-texto. Os nomes
  coincidem com `MarkingColor` para permitir a conversão no `app/` sem criar
  dependência entre as features.
- `AppSettings` — objeto imutável com `copyWith`, `toJson`, `fromJson`,
  igualdade e hash. Campos desconhecidos ou inválidos caem nos padrões.

`SettingsController` estende `ChangeNotifier`:

- `load()` carrega uma única vez e preserva o estado padrão em caso de erro.
- Cada `set...` atualiza o estado, notifica a interface e enfileira a gravação
  (`_writes`) para evitar escritas simultâneas.
- `reset()` aplica `const AppSettings()` e persiste.
- `flush()`/`close()` aguardam as gravações; `dispose()` fecha o repositório.

## Dados

`JsonSettingsRepository` grava em
`<suporte do app>/settings/settings.json`:

```json
{
  "version": 1,
  "settings": {
    "themeMode": "dark",
    "accentColor": "teal",
    "viewerStartWithSelection": true,
    "viewerOpenAnnotationsOnStart": false,
    "viewerHighlightColor": "yellow"
  }
}
```

A leitura aceita o objeto aninhado em `settings` ou o formato plano e ignora
arquivos vazios/corrompidos. A gravação é atômica
(`core/storage/atomic_file.dart`: arquivo `.tmp` + `rename`), preservando o JSON
anterior se a escrita falhar. `createSettingsRepository()` é a fábrica usada em
produção.

## Apresentação

São duas telas independentes:

- `SettingsPage` — título **Configurações**, corpo `AppSettingsView`:
  `SegmentedButton` de tema, `ChoiceChip`s de cor de destaque, atalho
  **Configurações do visualizador** e botão **Restaurar padrões**. O atalho
  empurra `ViewerSettingsPage` com o mesmo controlador.
- `ViewerSettingsPage` — título **Configurações do visualizador**, corpo
  `ViewerSettingsView`: `SwitchListTile`s de abertura, `ChoiceChip`s de cor do
  marca-texto e a seção de recursos futuros.

Cada tela envolve o conteúdo em um `ListenableBuilder` para refletir as
mudanças do controlador. A Home expõe o botão `open-settings` na AppBar, e o
`ViewerAppBar` expõe o botão `viewer-settings`; os dois callbacks são ligados no
`app/` para empurrar a rota correspondente com o mesmo controlador.

## Integração com o app

`DetiumApp` cria (ou recebe por injeção) o `SettingsController` e:

- envolve o `MaterialApp` em `ListenableBuilder`, aplicando
  `ColorScheme.fromSeed` claro/escuro e `themeMode`;
- passa `viewerStartWithSelection` e `viewerOpenAnnotationsOnStart` ao
  `PdfViewerPage`, além de `onOpenViewerSettings` para abrir a tela separada
  pelo botão do leitor;
- converte `ViewerHighlightColor` para `MarkingColor` ao criar marcações livres
  e vinculadas.

`PdfViewerPage` aplica as opções no `initState` (`PdfEngine.setTool` e
`ValueNotifier<bool> _isAnnotationsOpen`). As AppBars da Home e do leitor usam
`colorScheme.primary/onPrimary`, então a cor de destaque escolhida aparece em
toda a interface.

## Testes

| Arquivo | Cobertura |
|---|---|
| `test/app_settings_test.dart` | Padrões, `copyWith`, JSON completo, tolerância a campos inválidos e rótulos |
| `test/settings_controller_test.dart` | Carga, alterações com notificação/persistência, no-op sem mudança e restauração dos padrões |
| `test/json_settings_repository_test.dart` | Caminho do arquivo, formato, persistência entre instâncias, arquivo vazio/corrompido e formato plano |
| `test/settings_page_test.dart` | Tela geral (tema, cor, restaurar), abertura da tela do visualizador, ajustes no leitor, botão `viewer-settings` da AppBar e aplicação do tema no `MaterialApp` |
