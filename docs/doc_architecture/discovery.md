[← Voltar ao índice](../README.md)

# Descoberta de PDFs — implementação

> **Status:** ✅ Android, Linux e Windows (busca manual no desktop e busca automática opcional nas três plataformas); indisponível no iOS/macOS.

A feature `discovery` fica separada da `library` e da apresentação: o domínio
não importa widgets nem `dart:io`; a apresentação não varre diretórios e não
conhece detalhes da plataforma.

## Estrutura

```text
lib/features/discovery/
├── data/
│   ├── directory_picker.dart        # adaptador file_picker para escolher pasta
│   ├── io_pdf_discovery.dart        # implementação dart:io (Android/Linux/Windows)
│   ├── pdf_access.dart              # permissão de armazenamento no Android
│   └── pdf_discovery_factory.dart   # cria IoPdfDiscovery somente se suportado
├── domain/
│   ├── discovery_directory.dart     # DiscoveryDirectory { path, recursive }
│   ├── pdf_discovery.dart           # modelos, eventos, request e contrato
│   ├── pdf_discovery_controller.dart# estado observável da pesquisa
│   └── pdf_search_coordinator.dart  # busca automática, permissão e preferência
└── presentation/
    └── pdf_search_settings.dart     # PdfSearchScope e controles de busca automática
```

A disponibilidade da plataforma é controlada em um único ponto:
`lib/core/platform/app_capabilities.dart` expõe `supportsPdfDiscovery`, que é
verdadeiro em Android, Linux e Windows. `createPdfDiscovery()` retorna `null`
quando a capacidade não é suportada (iOS e macOS nesta versão). No Android, a
varredura usa o diretório compartilhado `/storage/emulated/0` (recursivo) e
depende da permissão de armazenamento gerenciada por `PdfAccess`.

## Domínio

- `DiscoveryDirectory` — `path` e `recursive` (padrão `false`), com
  `normalizedPath` via `normalizeFilePath` e JSON `{path, recursive}`. A ordem
  dos diretórios na solicitação define a prioridade da busca.
- `DiscoveredPdf` — `path`, `name`, `size` e `modifiedAt`. Resultados são
  temporários e não são persistidos na biblioteca.
- `DiscoveryCancellation` — token cooperativo com `cancel()` e `isCancelled`.
- `PdfDiscoveryIssue` — problema não fatal (`path`, `message`), como diretório
  inexistente/sem permissão ou arquivo removido durante a busca.
- Eventos selados (`sealed class PdfDiscoveryEvent`):
  - `PdfFoundEvent(DiscoveredPdf)`;
  - `PdfDiscoveryIssueEvent(PdfDiscoveryIssue)`;
  - `PdfDiscoveryCompletedEvent(foundCount:, limitReached:, cancelled:)`.
- `PdfDiscoveryRequest` — `directories`, `maxResults` (padrão
  `defaultMaxResults = 100`, com teto fixo `maxAllowedResults = 100`) e
  `cancellation` obrigatório.
- Contrato `PdfDiscovery`:

  ```dart
  abstract interface class PdfDiscovery {
    Stream<PdfDiscoveryEvent> discover(PdfDiscoveryRequest request);
  }
  ```

## Implementação `IoPdfDiscovery`

`lib/features/discovery/data/io_pdf_discovery.dart` implementa `PdfDiscovery`
usando `dart:io` (`Directory.list`) como `async*` Stream, sem bloquear a UI e
sem carregar todos os resultados de uma só vez:

1. Ajusta `maxResults` ao intervalo de 0 a 100 (`maxAllowedResults`); se for
   menor ou igual a zero, conclui imediatamente com `foundCount: 0`.
2. Percorre `request.directories` **na ordem configurada**, parando se houver
   cancelamento ou limite atingido.
3. Valida cada diretório com `Directory.exists()`; caminho vazio, inexistente ou
   inacessível gera `PdfDiscoveryIssueEvent` e a busca continua no próximo.
4. Faz a varredura com uma fila explícita (`Queue<Directory>`): inclui
   subdiretórios somente quando `recursive == true` e usa
   `list(followLinks: false)` para não seguir links simbólicos.
5. Ignora entidades que não sejam arquivos regulares e filtra a extensão `.pdf`
   sem diferenciar maiúsculas/minúsculas.
6. Deduplica caminhos normalizados (`seenPaths`) antes de ler o arquivo,
   evitando repetição quando diretórios se sobrepõem ou usam separadores/regras
   diferentes de plataforma. `IoPdfDiscovery` aceita `windowsPathStyle` opcional
   para testes.
7. Confirma o tipo do arquivo além da extensão: lê os primeiros 1024 bytes e
   procura a assinatura `%PDF-`. Arquivo sem a assinatura é ignorado; falha de
   leitura/`stat` vira aviso não fatal.
8. Emite `PdfFoundEvent` com tamanho e data de modificação; ao alcançar
   `maxResults`, marca `limitReached` e encerra controladamente.
9. Ao final emite `PdfDiscoveryCompletedEvent`, com `cancelled: true` quando o
   cancelamento ocorreu antes do limite (o cancelamento não é tratado como
   erro).
10. Erros de `FileSystemException` ao listar um diretório viram
    `PdfDiscoveryIssueEvent` e não abortam os demais diretórios.

No desktop, a busca manual só ocorre nos diretórios escolhidos pelo usuário; no
Android, o coordenador usa a pasta compartilhada do aparelho, condicionado à
preferência e à permissão de acesso. Em nenhuma plataforma a busca bloqueia a
interface.

## Persistência dos diretórios

Os diretórios ficam nas configurações JSON
(`<suporte>/settings/settings.json`) no campo `discoveryDirectories`, e a
preferência de busca automática fica em `autoPdfSearchEnabled` (padrão
`false`). O
`AppSettings` valida e deduplica caminhos preservando a ordem cadastrada; o
`SettingsController` expõe operações para atualizar a lista, adicionar/remover
diretório e alternar recursividade por diretório. Um caminho salvo que deixe de
existir ou perca acesso não causa falha geral na Home: a busca apenas registra o
aviso correspondente.

## Busca automática e permissão

`PdfSearchCoordinator` (`domain/pdf_search_coordinator.dart`) controla a
preferência `autoPdfSearchEnabled` e o fluxo de permissão:

- no Android, `enable()` pede permissão via `PdfAccess.request()` (com
  `permission_handler`/`device_info_plus` na implementação padrão) e só ativa a
  preferência quando concedida;
- ao carregar as configurações ou ligar a preferência, dispara uma busca
  automática uma única vez (`search(automatic: true)`) usando os diretórios
  configurados no desktop e `PdfSearchCoordinator.androidDirectories` no
  Android;
- se a permissão estiver ausente/revogada, expõe `permissionMissing` e não
  varre; `restoreAccess()` pede novamente e pesquisa se concedida, enquanto
  `openSystemSettings()` abre as configurações do sistema;
- ao desligar a preferência, cancela a busca automática em andamento; no Android
  também limpa os resultados temporários;
- `PdfSearchScope` (InheritedWidget em `presentation/pdf_search_settings.dart`)
  disponibiliza o coordenador para a Home e a tela de configurações.

## Controller e integração com a Home

`PdfDiscoveryController` (`domain/pdf_discovery_controller.dart`) é um
`ChangeNotifier` que:

- expõe `results`, `issues`, `isRunning`, `hasSearched`, `wasCancelled`,
  `limitReached` e `error`;
- em `search(directories, maxResults:)` limita `maxResults` a no máximo 100,
  substitui resultados/avisos da execução anterior, cria uma
  `DiscoveryCancellation` e consome o Stream; cada
  `PdfFoundEvent` é filtrado com `library.isDuplicate` (caminho normalizado,
  depois metadados + hash) e por caminho normalizado repetido antes de entrar em
  `results`;
- `cancel()` solicita cancelamento preservando os resultados já encontrados;
- `clear()` descarta resultados/avisos temporários e reinicia o estado;
- `addToLibrary(pdf)` chama explicitamente `library.addDocument` e remove o
  item de `results`;
- `dispose()` cancela a execução ativa.

Na Home (`lib/features/home/presentation/widgets/home_discovery_section.dart`),
a seção **PDFs encontrados** exibe os controles quando `supportsPdfDiscovery` é
verdadeiro e o controller existe. Caso contrário (iOS/macOS) mostra
"Descoberta automática indisponível." e nenhuma ação de busca. No desktop, a
seção oferece iniciar/cancelar a busca e os estados descritos em
[Home](../doc_app/ux_home.md); no Android, quando a busca automática está
desligada mostra um atalho para abrir as configurações, e quando falta permissão
mostra os botões **Permitir acesso** e **Abrir configurações**. Em ambas as
plataformas o resultado é temporário; os resultados usam `DiscoveredPdfCard` e
não são adicionados à biblioteca sem ação do usuário.

O cadastro manual de caminho, seletor de pasta (`pickDiscoveryDirectory` via
`file_picker`), recursividade por diretório e remoção ficam em
**Configurações → Geral → Diretórios de pesquisa** (`DiscoverySettings`),
visível apenas no desktop. O switch **Busca automática de PDFs** fica em
`PdfSearchSettings`, na aba Geral, visível nas plataformas suportadas.

`pickDiscoveryDirectory` é injetável em `DetiumApp` e é repassado por
`AppPagesController` até `SettingsPage` para os testes.

## Testes

| Arquivo | Cobertura |
|---|---|
| `test/features/discovery/io_pdf_discovery_test.dart` | Recursividade/ordem, sobreposição de diretórios POSIX/Windows, limite, teto de 100 PDFs, cancelamento preservando resultados, diretórios inválidos, arquivos com extensão `.pdf` sem cabeçalho válido e limite zero |
| `test/features/discovery/pdf_discovery_controller_test.dart` | Deduplicação contra a biblioteca e caminhos repetidos, não adição automática, adição explícita, cancelamento, limite, teto de 100 PDFs e limpeza |
| `test/core/app_capabilities_test.dart` | Descoberta habilitada em Android/Linux/Windows e fábrica nula em iOS/macOS |
| `test/features/discovery/pdf_access_test.dart` | Consulta, solicitação e abertura das configurações de permissão no Android |
| `test/features/discovery/pdf_search_coordinator_test.dart` | Ativação/desativação, busca automática ao abrir, permissão negada/revogada, cancelamento e limpeza |
| `test/features/discovery/pdf_search_app_test.dart` | Integração do escopo e do coordenador com o app |
| `test/features/discovery/pdf_search_settings_test.dart` | Switch de busca automática, confirmação e estados de permissão/diretório |
| `test/features/home/home_page_test.dart` | Busca usando diretórios configurados, estados Android/desktop, permissão, estados e ações dos cartões |
| `test/features/settings/settings_page_test.dart` | Administração dos diretórios de pesquisa na tela geral (cadastro, seletor de pasta, subpastas e remoção), ocultação no mobile e repasse do seletor pelo `DetiumApp` |
| `test/features/settings/app_settings_test.dart`, `settings_controller_test.dart` | Persistência, validação, deduplicação e ordem dos diretórios |
