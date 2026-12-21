[← Voltar ao índice](../README.md)

# Módulo Home

> **Status:** ✅ implementado no desktop (Linux/Windows); mobile em validação.

## Estado atual

Ao abrir o app, o usuário vê a **Home** (não mais o visualizador vazio):

1. **Identidade** — título **Detium** em uma AppBar com a cor de destaque do app
   (azul por padrão) e a frase "Leia melhor. Anote. Volte.".
2. **Configurações** — ícone de engrenagem na AppBar abre a tela de
   configurações gerais do app (tema e cor de destaque), que também tem um
   atalho para a tela separada **Configurações do visualizador**. Essa tela do
   leitor também é aberta pelo botão de configuração na AppBar do próprio
   visualizador.
3. **Ação principal** — botão **Abrir PDF**, que abre o seletor de arquivos e, só
   depois que o arquivo é escolhido e passa nas verificações (extensão `.pdf`,
   existência e arquivo não vazio), entra no visualizador.
   Cancelar ou falhar mantém o usuário na Home.
4. **Recentes** — lista dos últimos PDFs abertos (até 20), ordenados pelo último
   acesso, cada item em um card arredondado com borda sutil e com:
   - nome do arquivo;
   - caminho local (quando disponível);
   - progresso de leitura (`Página X de Y`);
   - data relativa do último acesso (ex.: "há 2 dias");
   - botão para remover o item do histórico.
5. **Estado vazio** — mensagem amigável quando ainda não há livros recentes.
6. **Espera bloqueante** — enquanto o seletor está aberto (ou o arquivo está sendo
   validado/aberto), um overlay com `ModalBarrier` e indicador de progresso cobre a
   tela inteira (inclusive AppBar), com `AbsorbPointer`/`ExcludeFocus` e `PopScope`
   impedindo cliques, foco, atalhos e voltar. Toques repetidos não abrem outro seletor.

Ao tocar em um item, o arquivo é validado antes da navegação e o visualizador abre
direto na **última página lida**. Se o arquivo não existir mais no caminho salvo, a
Home permanece aberta e mostra o aviso em um card flutuante com fade. Falhas de
seleção/validação também aparecem no card flutuante na Home.

## Histórico de leitura

- **Banco:** SQLite via `sqflite_common_ffi`/`sqlite3`, aberto em
  `lib/core/database/app_database.dart`.
- **Local do arquivo:** pasta própria `database/` dentro do diretório de suporte do
  app (`<suporte do app>/database/detium.db`). No Linux, o diretório fica em
  `~/.local/share/<app>/database/`.
- **Tabela:** `reading_history`
  - `path` (chave primária), `name`, `page_count`, `last_page`, `last_opened_at`.
- **Limite:** no máximo 20 registros; os mais antigos são removidos ao inserir novos.
- **Gravação:** a atualização da página acontece com debounce de 400 ms e é
  descarregada ao fechar o PDF ou sair do visualizador. As listas em memória são
  atualizadas na hora e as gravações no SQLite são encadeadas em segundo plano; por
  padrão o `sqflite_common_ffi` executa as consultas em um isolate separado.
- **Plataformas:** no desktop Linux o caminho local é estável e o histórico
  persiste entre execuções. O mobile ainda depende de validação do acesso ao
  arquivo e da persistência SQLite nesses alvos.
- **Injeção:** `DetiumApp(history: ..., pickPdf: ...)` permite injetar um
  `ReadingHistory` e/ou um seletor alternativos em testes.

### Componentes e arquivos

| Componente | Arquivo | Responsabilidade |
|---|---|---|
| Tela Home | [`lib/features/home/presentation/home_page.dart`](../../lib/features/home/presentation/home_page.dart) | Layout, lista de recentes, estado vazio/loading e espera bloqueante com aviso flutuante de erro |
| Item recente | [`lib/features/home/presentation/widgets/recent_book_tile.dart`](../../lib/features/home/presentation/widgets/recent_book_tile.dart) | Card arredondado com nome, caminho, progresso, data relativa e remover |
| Seletor + validação | [`lib/features/viewer/data/pdf_file_picker.dart`](../../lib/features/viewer/data/pdf_file_picker.dart) | `pickValidatedPdf` e `validatePdfPath` |
| Resultado da seleção | [`lib/features/viewer/domain/pdf_selection.dart`](../../lib/features/viewer/domain/pdf_selection.dart) | `PdfSelectionResult`: cancelado, falha ou sucesso validado (caminho) |
| Overlay de bloqueio | [`lib/core/widgets/blocking_wait_overlay.dart`](../../lib/core/widgets/blocking_wait_overlay.dart) | `ModalBarrier` + progresso + mensagem sobre o app inteiro |
| Estado do histórico | [`lib/features/history/domain/reading_history.dart`](../../lib/features/history/domain/reading_history.dart) | `ChangeNotifier`: carrega, registra abertura/progresso, remove e serializa gravações |
| Modelo | [`lib/features/history/domain/reading_history_entry.dart`](../../lib/features/history/domain/reading_history_entry.dart) | `ReadingHistoryEntry` e `resumePage` |
| Contrato | [`lib/features/history/domain/reading_history_repository.dart`](../../lib/features/history/domain/reading_history_repository.dart) | Interface de persistência |
| SQLite | [`lib/features/history/data/sqlite_history_repository.dart`](../../lib/features/history/data/sqlite_history_repository.dart) | Cria/migra a tabela e executa CRUD/limite |
| Memória (testes) | [`lib/features/history/data/in_memory_history_repository.dart`](../../lib/features/history/data/in_memory_history_repository.dart) | Mesma semântica sem disco |
| Abertura do banco | [`lib/core/database/app_database.dart`](../../lib/core/database/app_database.dart) | Abre `<suporte>/database/detium.db` e cria a pasta |
| Fábrica | [`lib/features/history/data/history_repository_factory.dart`](../../lib/features/history/data/history_repository_factory.dart) | Cria o repositório SQLite local |
| Ligação com o app | [`lib/app/controllers/app_pages_controller.dart`](../../lib/app/controllers/app_pages_controller.dart) | Mantém o navegador, valida seleção/recentes antes de entrar no leitor e abre as telas de configurações |
| Registro no histórico | [`lib/app/controllers/reading_history_recorder.dart`](../../lib/app/controllers/reading_history_recorder.dart) | Encaminha abertura e progresso do leitor para o `ReadingHistory` |

## Ainda planejado

- Arrastar e soltar um `.pdf` em qualquer ponto da janela.
- Miniaturas da primeira página em cache (geradas sob demanda).
- Acesso às configurações.
- Histórico persistente no Android/iOS (acesso estável ao arquivo e validação do
  SQLite no mobile).
- Restaurar zoom junto com a página (hoje só a página é retomada).

## Critérios de aceite

- [x] Abrir o app sem documento mostra a Home, não o visualizador vazio.
- [x] "Abrir PDF" bloqueia o app durante a seleção/validação e só entra no visualizador
  com um PDF validado.
- [x] Cancelar a seleção ou falhar na validação permanece na Home com aviso exibido.
- [x] Recentes aparecem após abrir um arquivo e sobrevivem ao reinício do app
  (desktop, SQLite).
- [x] Abrir pelo histórico valida o arquivo e retoma na última página lida.
- [x] Remover item do histórico atualiza a lista e o banco.
- [x] Nenhuma operação de banco roda na thread de UI (isolate do `sqflite_common_ffi`).
- [ ] Arrastar e soltar arquivos.
- [ ] Miniaturas e configurações.
- [ ] Persistência no mobile (validação de acesso ao arquivo e SQLite).
