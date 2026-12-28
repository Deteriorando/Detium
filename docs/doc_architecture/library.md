[← Voltar ao índice](../README.md)

# Biblioteca e favoritos — implementação

> **Status:** ✅ implementado (SQLite compartilhado, schema versão 2).

A feature `library` segue o padrão feature-first (`domain/`, `data/` e
`presentation` indireta via Home) e mantém a biblioteca de documentos do
usuário separada da descoberta temporária de PDFs.

## Modelo e persistência

### Tabela `pdfs`

O schema fica centralizado em `lib/core/database/app_database_schema.dart`,
compartilhado pelas features `history` e `library` no mesmo arquivo
`<suporte>/database/detium.db`:

```sql
CREATE TABLE IF NOT EXISTS pdfs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  path TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  file_size INTEGER,
  modified_at INTEGER,
  content_hash TEXT,
  is_favorite INTEGER NOT NULL DEFAULT 0,
  added_at INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_pdfs_is_favorite ON pdfs(is_favorite);
```

### Migração incremental

`appDatabaseSchemaVersion = 2`. `openAppDatabase` recebe `onUpgrade` e chama
`upgradeAppDatabaseSchema`:

- na criação do banco (`onCreate`), `createAppDatabaseSchema` cria
  `reading_history` (com índice por `last_opened_at`) e `pdfs` (com índice por
  `is_favorite`);
- na migração v1 → v2, se a tabela `pdfs` não existir, ela é criada; se já
  existir (por exemplo, um banco anterior sem os campos novos), as colunas
  ausentes (`file_size`, `modified_at`, `content_hash`, `is_favorite`,
  `added_at`) são adicionadas uma a uma com `ALTER TABLE ... ADD COLUMN`;
- tabelas nunca são recriadas e nenhum dado existente é apagado; os documentos
  já cadastrados recebem `is_favorite = 0` e não viram favoritos
  automaticamente.

`SqliteReadingHistoryRepository` e `SqliteLibraryRepository` usam a mesma versão
e o mesmo schema; cada um mantém sua própria conexão lógica via
`openAppDatabase`, mas aponta para o mesmo `detium.db`.

### Modelo

`LibraryDocument` (`lib/features/library/domain/library_document.dart`):

- `id` (chave do registro em `pdfs`), `path`, `name`, `isFavorite`, `addedAt`;
- metadados opcionais `fileSize`, `modifiedAt` e `contentHash`;
- `normalizedPath` usa `normalizeFilePath` (`core/files/file_path_identity.dart`)
  apenas como chave de comparação de caminho, não como identidade permanente do
  conteúdo;
- `copyWith`, igualdade e hash incluem todos os campos.

### Repositório

Contrato `LibraryRepository` (`domain/library_repository.dart`):

- `loadAll()` — todos os documentos ordenados por `name COLLATE NOCASE ASC`;
- `loadFavorites()` — `SELECT * FROM pdfs WHERE is_favorite = 1 ORDER BY name
  COLLATE NOCASE ASC`;
- `upsert(...)` — em transação: se o caminho já existe, atualiza nome, tamanho,
  data de modificação e hash mantendo `id`, `is_favorite` e `added_at`; senão
  insere com `is_favorite = 0`;
- `setFavorite(id, favorite:)` — atualiza somente
  `UPDATE pdfs SET is_favorite = ? WHERE id = ?` (`1`/`0`), sem criar outro
  registro;
- `delete(id)` e `close()`.

Implementações:

- `SqliteLibraryRepository` (`data/sqlite_library_repository.dart`) — produção;
- `InMemoryLibraryRepository` (`data/in_memory_library_repository.dart`) — mesma
  semântica sem disco para testes;
- `LibraryFileInspector` / `IoLibraryFileInspector` — inspeciona tamanho e data
  de modificação e calcula hash sob demanda;
- `createLibraryRepository()` e `createLibraryFileInspector()` — fábricas em
  `data/library_repository_factory.dart`.

### Arquivos auxiliares em `core/files`

- `file_path_identity.dart` — `normalizeFilePath` padroniza separadores e
  normaliza caminhos POSIX (`\` vira `/`, preserva caixa) e Windows (`/` vira
  `\`, normaliza com regras Windows e ignora maiúsculas/minúsculas);
  `fileNameOfPath` extrai o nome aceitando os dois separadores.
- `content_hash.dart` — `Sha256` incremental próprio, usado somente quando os
  metadados (tamanho + data de modificação) já coincidem, evitando processamento
  pesado em todos os arquivos da biblioteca.

## Controller

`LibraryController` (`domain/library_controller.dart`) estende `ChangeNotifier`:

- `load()` lê o repositório, mescla alterações feitas durante a carga, ordena
  por nome (fallback por caminho) e expõe `documents`/`favorites` como listas
  imutáveis; `favorites` filtra os mesmos objetos da biblioteca, sem cópia de
  documentos;
- `containsPath(path)` e `findByPath(path)` comparam caminho normalizado;
- `addFromPath(path:, name:)` inspeciona o arquivo e delega para `addDocument`;
- `addDocument(...)` faz upsert sem duplicar registros, preservando o caminho
  já cadastrado quando a diferença é apenas de caixa/separador e mantendo
  `addedAt` original em atualizações;
- `toggleFavorite(id)` / `setFavorite(id, favorite:)` atualizam o estado em
  memória imediatamente (a UI reflete na hora) e enfileiram a gravação no
  repositório; nunca criam um segundo registro;
- `remove(id)` remove da lista e do banco;
- `isDuplicate(path:, fileSize:, modifiedAt:)` verifica primeiro o caminho
  normalizado; sem correspondência, procura candidatos com mesmo tamanho e data
  de modificação, calcula o hash do arquivo encontrado e compara com o hash
  armazenado (ou calculado e persistido sob demanda) dos candidatos. Metadados
  isolados nunca são prova definitiva de duplicidade;
- gravações são serializadas em `_writes`; `close()` aguarda a fila e fecha o
  repositório; `dispose()` agenda o fechamento.

## Integração com o app e a Home

- `DetiumApp` cria `LibraryController` com SQLite e inspetor de produção (ou
  recebe um injetado em testes) e o injeta na `HomePage`.
- `HomePage` exibe **Minha biblioteca** e **Favoritos** usando o mesmo
  `LibraryDocumentCard` (`PdfSquareCard`), com estrela que chama
  `toggleFavorite`; os cartões chamam `onOpenLibraryDocument`.
- `AppPagesController.openLibraryDocument` valida o caminho salvo e abre o
  visualizador pelo mesmo fluxo de `openPath`, que também consulta
  `ReadingHistory.findByPath` (caminho normalizado) para retomar a última página
  lida; `openDiscoveredPdf` faz o mesmo para um resultado temporário e
  `openRecent` reaproveita o fluxo passando o caminho do registro.
- `ReadingHistoryRecorder` registra toda abertura de PDF (inclusive as que
  vieram da descoberta) chamando `library.addFromPath`, garantindo que o
  documento aberto apareça na biblioteca. Biblioteca e histórico preservam o
  caminho já salvo quando o mesmo PDF é reconhecido pelo caminho normalizado,
  evitando duplicatas e mantendo anotações, marcações e desenhos associados.
- `PdfDiscoveryController` consulta `library.isDuplicate` antes de exibir um
  resultado e só chama `addDocument` quando o usuário aciona **Adicionar à
  biblioteca**.

## Testes

| Arquivo | Cobertura |
|---|---|
| `test/features/library/library_controller_test.dart` | Carga, cadastro, favoritos compartilhando documentos, persistência, deduplicação por caminho normalizado/metadados/hash e remoção |
| `test/features/library/sqlite_library_repository_test.dart` | Criação do schema, migração incremental preservando dados, `loadFavorites`, `setFavorite` sem duplicar e CRUD |
| `test/core/content_hash_test.dart` | Cálculo SHA-256 incremental por blocos |
| `test/features/home/home_page_test.dart` | Estrela de favorito, reutilização dos cartões e reflexo imediato em Favoritos |

Para detalhes da UI e dos fluxos de abertura, veja
[Home](../doc_app/ux_home.md) e [Descoberta de PDFs](discovery.md).
