[← Voltar ao índice](../README.md)

# Descoberta de PDFs — implementação

> **Status:** ✅ desktop Linux/Windows; indisponível no Android nesta versão.

A feature `discovery` fica separada da `library` e da apresentação: o domínio
não importa widgets nem `dart:io`; a apresentação não varre diretórios e não
conhece detalhes da plataforma.

## Estrutura

```text
lib/features/discovery/
├── data/
│   ├── directory_picker.dart        # adaptador file_picker para escolher pasta
│   ├── io_pdf_discovery.dart        # implementação dart:io (Linux/Windows)
│   └── pdf_discovery_factory.dart   # cria IoPdfDiscovery somente se suportado
└── domain/
    ├── discovery_directory.dart     # DiscoveryDirectory { path, recursive }
    ├── pdf_discovery.dart           # modelos, eventos, request e contrato
    └── pdf_discovery_controller.dart# estado observável da pesquisa
```

A disponibilidade da plataforma é controlada em um único ponto:
`lib/core/platform/app_capabilities.dart` expõe `supportsPdfDiscovery`, que só
é verdadeiro quando `currentAppPlatformFamily == AppPlatformFamily.desktop` e a
plataforma é Linux ou Windows. `createPdfDiscovery()` retorna `null` quando a
capacidade não é suportada (Android/iOS/macOS nesta versão).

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

A busca só ocorre nos diretórios escolhidos pelo usuário; o sistema inteiro
nunca é varrido automaticamente.

## Persistência dos diretórios

Os diretórios ficam nas configurações JSON
(`<suporte>/settings/settings.json`) no campo `discoveryDirectories`. O
`AppSettings` valida e deduplica caminhos preservando a ordem cadastrada; o
`SettingsController` expõe operações para atualizar a lista, adicionar/remover
diretório e alternar recursividade por diretório. Um caminho salvo que deixe de
existir ou perca acesso não causa falha geral na Home: a busca apenas registra o
aviso correspondente.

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

Na Home (`lib/features/home/presentation/home_page.dart`), a seção **PDFs
encontrados** só exibe os controles quando `supportsPdfDiscovery` é verdadeiro e
o controller existe. Caso contrário mostra "Descoberta automática
indisponível." (com orientação de importação manual no celular) e nenhuma ação
de busca. No desktop a seção oferece apenas iniciar/cancelar a busca e os
estados descritos em [Home](../doc_app/ux_home.md); o cadastro manual de
caminho, seletor de pasta (`pickDiscoveryDirectory` via `file_picker`),
recursividade por diretório e remoção ficam em **Configurações → Diretórios de
pesquisa** (`DiscoverySettings`). Os resultados usam `DiscoveredPdfCard` e não
são adicionados à biblioteca sem ação do usuário.

`pickDiscoveryDirectory` é injetável em `DetiumApp` e é repassado por
`AppPagesController` até `SettingsPage` para os testes.

## Testes

| Arquivo | Cobertura |
|---|---|
| `test/features/discovery/io_pdf_discovery_test.dart` | Recursividade/ordem, sobreposição de diretórios POSIX/Windows, limite, teto de 100 PDFs, cancelamento preservando resultados, diretórios inválidos, arquivos com extensão `.pdf` sem cabeçalho válido e limite zero |
| `test/features/discovery/pdf_discovery_controller_test.dart` | Deduplicação contra a biblioteca e caminhos repetidos, não adição automática, adição explícita, cancelamento, limite, teto de 100 PDFs e limpeza |
| `test/core/app_capabilities_test.dart` | Descoberta desativada no mobile e fábrica nula; desktop segue Linux/Windows |
| `test/features/home/home_page_test.dart` | Busca usando diretórios configurados, ocultação no mobile, estados e ações dos cartões |
| `test/features/settings/settings_page_test.dart` | Administração dos diretórios de pesquisa na tela geral (cadastro, seletor de pasta, subpastas e remoção), ocultação no mobile e repasse do seletor pelo `DetiumApp` |
| `test/features/settings/app_settings_test.dart`, `settings_controller_test.dart` | Persistência, validação, deduplicação e ordem dos diretórios |
