[← Voltar ao índice](../README.md)

# Módulo Home

> **Status:** ✅ implementado no desktop (Linux/Windows) e no mobile (Android),
> com biblioteca, descoberta de PDFs (manual no desktop e busca automática no
> Android/Linux/Windows), favoritos, seções empilhadas verticalmente e fileiras
> horizontais de cartões quadrados.

## Estado atual

Ao abrir o app, o usuário vê a **Home** (não mais o visualizador vazio):

1. **Identidade** — título **Detium** em uma AppBar com a cor de destaque do app
   (azul por padrão) e a frase "Leia melhor. Anote. Volte.".
2. **Configurações** — ícone de engrenagem na AppBar abre a tela de
   configurações gerais do app, dividida nas abas **Geral** (tema, cor de
   destaque, arredondamento dos cartões, busca automática de PDFs, diretórios
   de pesquisa no desktop, atualizações e depuração) e **Sobre** (versão,
   criador e texto informativo). A aba Geral tem um atalho para a tela separada
   **Configurações do visualizador**, que também é aberta pelo botão de
   configuração na AppBar do próprio visualizador.
3. **Ação principal** — botão **Abrir PDF**, que abre o seletor de arquivos e, só
   depois que o arquivo é escolhido e passa nas verificações (extensão `.pdf`,
   existência e arquivo não vazio), entra no visualizador. Cancelar ou falhar
   mantém o usuário na Home. Ao abrir, o PDF é registrado na biblioteca e no
   histórico.
4. **Minha biblioteca** — seção com os PDFs cadastrados na biblioteca (SQLite).
   Cada cartão mostra o nome, o caminho (oculto no mobile), abre o documento no
   visualizador pelo caminho salvo (retomando a última página lida, quando
   houver histórico) e traz a estrela para marcar/desmarcar como favorito.
5. **PDFs encontrados** — seção de descoberta disponível no Android, Linux e
   Windows. No desktop, permite iniciar/cancelar uma busca nos diretórios
   configurados em **Configurações → Geral → Diretórios de pesquisa**. No
   Android, usa a busca automática opcional sobre o armazenamento do aparelho,
   pedindo permissão de acesso; a seção também permite iniciar/cancelar a busca
   manual e orienta a ativar o recurso nas configurações. Os resultados são
   temporários e só entram na biblioteca por ação explícita.
6. **Favoritos** — seção que reutiliza os mesmos cartões e o mesmo componente de
   Minha biblioteca, filtrando somente os documentos com `is_favorite = 1`. A
   estrela marca/desmarca o documento e a mudança aparece imediatamente nas
   duas seções, sem criar um segundo registro. Abrir por Favoritos usa o mesmo
   caminho salvo e recupera os mesmos dados do documento.
7. **Recentes** — lista dos últimos PDFs abertos (até 20), ordenados pelo último
   acesso, cada item em um card arredondado com borda sutil e com:
   - nome do arquivo;
   - caminho local (quando disponível; oculto no mobile);
   - progresso de leitura (`Página X de Y`);
   - data relativa do último acesso (ex.: "há 2 dias");
   - botão para remover o item do histórico.
8. **Estado vazio** — mensagens amigáveis quando ainda não há documentos na
   biblioteca, favoritos, resultados de descoberta ou livros recentes.
9. **Espera bloqueante** — enquanto o seletor está aberto (ou o arquivo está sendo
   validado/aberto), um overlay com `ModalBarrier` e indicador de progresso cobre a
   tela inteira (inclusive AppBar), com `AbsorbPointer`/`ExcludeFocus` e `PopScope`
   impedindo cliques, foco, atalhos e voltar. Toques repetidos não abrem outro seletor.

Ao tocar em um item de **Minha biblioteca**, **Favoritos** ou **Recentes**, o
arquivo é validado antes da navegação e o visualizador abre pelo **caminho salvo**
direto na **última página lida**. O histórico é localizado pelo caminho
normalizado (`normalizeFilePath`), então registros do mesmo PDF criados com
separadores ou segmentos relativos diferentes continuam associados ao mesmo
documento. Anotações, marcações e desenhos também são filtrados pelo caminho
normalizado, recuperando tudo que pertence ao PDF independentemente da seção de
origem. Se o arquivo não existir mais no caminho salvo, a Home permanece aberta e
mostra o aviso em um card flutuante com fade. Falhas de seleção/validação também
aparecem no card flutuante na Home.

## Organização das seções e cartões

As três categorias principais (**Minha biblioteca**, **PDFs encontrados** e
**Favoritos**) ficam **empilhadas verticalmente**, tanto no desktop quanto no
celular. Elas não são abas e não substituem uma à outra; a navegação na Home é
sempre vertical.

Dentro de cada seção, os documentos aparecem em uma **fileira horizontal** de
cartões quadrados (`CardRail`), construída sob demanda com
`ListView.separated` horizontal em vez de um `Row` com todos os itens de uma vez.
A quantidade de cartões visíveis se adapta à largura disponível (cerca de 2,2 no
celular até 5 no desktop), mantendo a rolagem horizontal e evitando overflow em
bibliotecas grandes.

A borda esquerda dos cartões fica alinhada com o título da seção e com os
demais conteúdos dela (como estados vazios e itens recentes). Quando há mais
cartões do que cabem na tela, setas laterais
(`card-rail-previous`/`card-rail-next`) ocupam calhas próprias fora da área dos
cartões, sem sobrepor os itens, para avançar e voltar aproximadamente uma página
de cartões. As calhas laterais fazem parte da largura externa das seções, e o
título e o conteúdo são recuados na mesma medida para manter o alinhamento. No
desktop elas surgem com um hover suave (`AnimatedOpacity`) ao passar o mouse
sobre a fileira e somem ao sair; no celular ficam visíveis porque não há hover.
As setas são desabilitadas nas pontas e não aparecem quando todos os itens cabem
na largura disponível.

Os cartões usam `PdfSquareCard`, com cantos arredondados configuráveis pelo
usuário em **Configurações → Aparência → Arredondamento dos cartões de PDF**
(0 a 24 px, padrão 12 px). Minha biblioteca e Favoritos usam
`LibraryDocumentCard`; PDFs encontrados usa `DiscoveredPdfCard`, ambos apoiados
no mesmo cartão base. Capas/miniaturas são carregadas sob demanda quando
existirem; hoje o cartão exibe o ícone de PDF e o nome do arquivo.

## Favoritos

- O estado fica persistido na coluna `is_favorite` (`INTEGER NOT NULL DEFAULT 0`)
  da tabela `pdfs` no SQLite compartilhado (`detium.db`).
- A consulta de favoritos filtra `WHERE is_favorite = 1 ORDER BY name ASC`
  (sem distinção de maiúsculas/minúsculas), enquanto a biblioteca completa é
  ordenada por nome.
- Marcar/desmarcar atualiza somente o campo do registro existente
  (`UPDATE pdfs SET is_favorite = ? WHERE id = ?`) e notifica a interface; não
  há cópia do documento nem tabela separada.
- A migração do schema é incremental (`ALTER TABLE ... ADD COLUMN`), preserva os
  documentos existentes e atribui `0` aos registros antigos. Tabelas nunca são
  recriadas nem dados apagados.
- Detalhes de implementação em
  [Biblioteca e favoritos](../doc_architecture/library.md).

## Descoberta de PDFs

Disponível no **Android, Linux e Windows**. A capacidade é centralizada em
`supportsPdfDiscovery`, em `lib/core/platform/app_capabilities.dart`; a UI não
acessa `dart:io`. No Android, a busca usa o armazenamento compartilhado
(`/storage/emulated/0`, recursivo) e exige permissão do sistema; no desktop,
usa os diretórios cadastrados individualmente.

Na seção **PDFs encontrados** o usuário pode iniciar **Pesquisar PDFs** e
cancelar uma busca em andamento. No Android, quando a busca automática está
ativada, o app pesquisa uma vez ao abrir (ou quando o recurso é ligado) via
`PdfSearchCoordinator`; se a permissão for negada ou revogada, a seção mostra
os botões **Permitir acesso** e **Abrir configurações** e não executa a
varredura. No desktop, os diretórios são administrados na tela geral
**Configurações → Geral → Diretórios de pesquisa**, onde o usuário pode:

- adicionar um diretório digitando o caminho ou usando o seletor de pastas
  (`pickDiscoveryDirectory`, via `file_picker`);
- ativar/desativar **Incluir subpastas** por diretório (recursividade
  configurável individualmente);
- remover um diretório cadastrado.

No desktop, quando há diretórios configurados o botão **Pesquisar PDFs** fica
habilitado; sem diretórios, o botão aparece desabilitado e a orientação é
configurá-los em **Configurações**. A opção **Busca automática de PDFs** fica na
seção de mesmo nome da aba Geral e começa desativada; no Android ela pede
permissão ao usuário antes de ligar. Desligar a busca automática cancela a
execução automática em andamento e, no Android, limpa os resultados temporários,
mantendo a busca manual disponível no desktop.

Os diretórios ficam salvos nas configurações JSON
(`discoveryDirectories`), na ordem em que foram cadastrados; essa ordem define a
prioridade da busca. Caminhos vazios/inválidos são ignorados, duplicados são
deduplicados preservando a ordem, e um diretório salvo que deixou de existir ou
perdeu acesso não derruba a Home — vira um aviso da pesquisa.

Comportamento da descoberta:

- varredura assíncrona com `dart:io` (`Directory.list()`), sem bloquear a UI e
  sem carregar todos os resultados de uma só vez (eventos em `Stream`);
- respeita a ordem dos diretórios e a recursividade de cada um;
- valida a extensão `.pdf` (sem diferenciar maiúsculas/minúsculas) e confirma o
  cabeçalho `%PDF-` nos primeiros 1024 bytes antes de aceitar o arquivo;
- deduplica resultados por caminho normalizado (POSIX/Windows), inclusive em
  diretórios sobrepostos;
- não apresenta como novo um PDF que já está na biblioteca: compara primeiro o
  caminho normalizado e, quando não há correspondência, usa tamanho + data de
  modificação como indício e confirma com hash SHA-256 do conteúdo sob demanda;
- tem limite fixo de até 100 PDFs encontrados por execução
  (`maxAllowedResults = 100`, usado como padrão por `defaultMaxResults`); ao
  atingir o limite, encerra de forma controlada e avisa que podem existir mais
  arquivos;
- aceita cancelamento cooperativo, preserva os resultados já encontrados e
  sinaliza a interrupção sem tratar como erro;
- trata diretórios inexistentes/sem permissão e arquivos removidos durante a
  pesquisa como avisos não fatais, sem interromper os demais diretórios;
- **não** adiciona PDFs encontrados automaticamente à biblioteca nem copia
  arquivos para outro diretório. O cartão de resultado tem o botão **Adicionar à
  biblioteca** e o toque no cartão apenas abre o PDF (registrando-o na
  biblioteca, como qualquer abertura).

Estados exibidos na área de descoberta:

- nenhum diretório cadastrado no desktop (botão de pesquisa desabilitado);
- busca automática desativada no Android, com atalho para **Abrir
  configurações**;
- permissão ausente/revogada no Android, com **Permitir acesso** e **Abrir
  configurações**;
- pesquisa em andamento com `LinearProgressIndicator` e contagem de resultados;
- pesquisa cancelada, com resultados preservados;
- limite máximo de resultados atingido;
- nenhum PDF encontrado;
- diretório indisponível ou sem permissão (um aviso por problema, sem listar
  pastas bloqueadas no Android);
- PDFs encontrados em fileira horizontal de cartões;
- erro durante a pesquisa;
- plataforma sem suporte (iOS/macOS): "Descoberta automática indisponível." sem
  controles de busca.

Detalhes de implementação em
[Descoberta de PDFs](../doc_architecture/discovery.md).

## Histórico de leitura

- **Banco:** SQLite via `sqflite_common_ffi`/`sqlite3`, aberto em
  `lib/core/database/app_database.dart`.
- **Local do arquivo:** pasta própria `database/` dentro do diretório de suporte do
  app (`<suporte do app>/database/detium.db`). No Linux, o diretório fica em
  `~/.local/share/<app>/database/`. O mesmo banco compartilha as tabelas
  `reading_history` e `pdfs`.
- **Tabela:** `reading_history`
  - `path` (chave primária), `name`, `page_count`, `last_page`, `last_opened_at`.
- **Limite:** no máximo 20 registros; os mais antigos são removidos ao inserir novos.
- **Gravação:** a atualização da página acontece com debounce de 400 ms e é
  descarregada ao fechar o PDF ou sair do visualizador. As listas em memória são
  atualizadas na hora e as gravações no SQLite são encadeadas em segundo plano; por
  padrão o `sqflite_common_ffi` executa as consultas em um isolate separado.
- **Plataformas:** o histórico persiste entre execuções no desktop Linux,
  Windows e Android (SQLite). A validação em iOS ainda depende de teste manual
  no aparelho.
- **Injeção:** `DetiumApp(history: ..., pickPdf: ..., library: ...,
  discoveryController: ..., pickDirectory: ...)` permite injetar histórico,
  seletor, biblioteca, descoberta e seletor de diretórios alternativos em testes.

### Componentes e arquivos

| Componente | Arquivo | Responsabilidade |
|---|---|---|
| Tela Home | [`lib/features/home/presentation/home_page.dart`](../../lib/features/home/presentation/home_page.dart) | Layout em seções verticais, estado de espera bloqueante, abertura/remoção de documentos e composição das seções |
| Seção Biblioteca/Favoritos | [`lib/features/home/presentation/widgets/home_library_section.dart`](../../lib/features/home/presentation/widgets/home_library_section.dart) | Seção reutilizada por Minha biblioteca e Favoritos, com loading, vazio e fileira de cartões |
| Seção PDFs encontrados | [`lib/features/home/presentation/widgets/home_discovery_section.dart`](../../lib/features/home/presentation/widgets/home_discovery_section.dart) | Controles, permissão, estados e resultados da descoberta de PDFs |
| Seção Recentes | [`lib/features/home/presentation/widgets/home_recents_section.dart`](../../lib/features/home/presentation/widgets/home_recents_section.dart) | Lista de recentes, loading, vazio e remoção de itens |
| Peças de seção | [`lib/features/home/presentation/widgets/home_section.dart`](../../lib/features/home/presentation/widgets/home_section.dart) | `HomeSection`, margem lateral, loading, estado vazio, aviso de status e vazio do histórico |
| Fileira horizontal | [`lib/features/home/presentation/widgets/card_rail.dart`](../../lib/features/home/presentation/widgets/card_rail.dart) | `ListView.separated` horizontal com quantidade de cartões adaptada à largura |
| Cartão base | [`lib/features/home/presentation/widgets/pdf_square_card.dart`](../../lib/features/home/presentation/widgets/pdf_square_card.dart) | Cartão quadrado com raio configurável, ícone, nome, subtítulo e ação no canto |
| Cartão da biblioteca/favoritos | [`lib/features/home/presentation/widgets/library_document_card.dart`](../../lib/features/home/presentation/widgets/library_document_card.dart) | Reutilizado por Minha biblioteca e Favoritos; estrela de favorito e abertura |
| Cartão encontrado | [`lib/features/home/presentation/widgets/discovered_pdf_card.dart`](../../lib/features/home/presentation/widgets/discovered_pdf_card.dart) | Resultado temporário; abre o PDF ou adiciona explicitamente à biblioteca |
| Item recente | [`lib/features/home/presentation/widgets/recent_book_tile.dart`](../../lib/features/home/presentation/widgets/recent_book_tile.dart) | Card arredondado com nome, caminho, progresso, data relativa e remover |
| Biblioteca | [`lib/features/library/domain/library_controller.dart`](../../lib/features/library/domain/library_controller.dart) | Estado observável, favoritos, cadastro/remoção e deduplicação por caminho/metadados/hash |
| Descoberta (estado) | [`lib/features/discovery/domain/pdf_discovery_controller.dart`](../../lib/features/discovery/domain/pdf_discovery_controller.dart) | Pesquisa, cancelamento, resultados temporários, avisos, limite e adição explícita à biblioteca |
| Descoberta (serviço) | [`lib/features/discovery/data/io_pdf_discovery.dart`](../../lib/features/discovery/data/io_pdf_discovery.dart) | Varredura assíncrona em Android/Linux/Windows com `dart:io`, cabeçalho `%PDF-`, limite e cancelamento |
| Busca automática | [`lib/features/discovery/domain/pdf_search_coordinator.dart`](../../lib/features/discovery/domain/pdf_search_coordinator.dart) | Preferência `autoPdfSearchEnabled`, coordenação da busca ao abrir/ativar, permissão e cancelamento |
| Permissão Android | [`lib/features/discovery/data/pdf_access.dart`](../../lib/features/discovery/data/pdf_access.dart) | Consulta, solicitação e abertura das configurações de acesso a arquivos |
| Controles de busca | [`lib/features/discovery/presentation/pdf_search_settings.dart`](../../lib/features/discovery/presentation/pdf_search_settings.dart) | `PdfSearchScope` e `PdfSearchSettings` (switch de busca automática e estados de permissão) |
| Capacidade | [`lib/core/platform/app_capabilities.dart`](../../lib/core/platform/app_capabilities.dart) | `supportsPdfDiscovery`: ponto único que libera descoberta em Android/Linux/Windows |
| Seletor + validação | [`lib/features/viewer/data/pdf_file_picker.dart`](../../lib/features/viewer/data/pdf_file_picker.dart) | `pickValidatedPdf` e `validatePdfPath` |
| Resultado da seleção | [`lib/features/viewer/domain/pdf_selection.dart`](../../lib/features/viewer/domain/pdf_selection.dart) | `PdfSelectionResult`: cancelado, falha ou sucesso validado (caminho) |
| Overlay de bloqueio | [`lib/core/widgets/blocking_wait_overlay.dart`](../../lib/core/widgets/blocking_wait_overlay.dart) | `ModalBarrier` + progresso + mensagem sobre o app inteiro |
| Estado do histórico | [`lib/features/history/domain/reading_history.dart`](../../lib/features/history/domain/reading_history.dart) | `ChangeNotifier`: carrega, registra abertura/progresso, remove e serializa gravações |
| Modelo do histórico | [`lib/features/history/domain/reading_history_entry.dart`](../../lib/features/history/domain/reading_history_entry.dart) | `ReadingHistoryEntry` e `resumePage` |
| Contrato do histórico | [`lib/features/history/domain/reading_history_repository.dart`](../../lib/features/history/domain/reading_history_repository.dart) | Interface de persistência |
| SQLite do histórico | [`lib/features/history/data/sqlite_history_repository.dart`](../../lib/features/history/data/sqlite_history_repository.dart) | Cria/migra a tabela e executa CRUD/limite |
| Memória (testes) | [`lib/features/history/data/in_memory_history_repository.dart`](../../lib/features/history/data/in_memory_history_repository.dart) | Mesma semântica sem disco |
| Abertura do banco | [`lib/core/database/app_database.dart`](../../lib/core/database/app_database.dart) | Abre `<suporte>/database/detium.db` e cria a pasta |
| Schema compartilhado | [`lib/core/database/app_database_schema.dart`](../../lib/core/database/app_database_schema.dart) | Versão 2, tabelas `reading_history`/`pdfs` e migração incremental |
| Fábrica do histórico | [`lib/features/history/data/history_repository_factory.dart`](../../lib/features/history/data/history_repository_factory.dart) | Cria o repositório SQLite local |
| Ligação com o app | [`lib/app/controllers/app_pages_controller.dart`](../../lib/app/controllers/app_pages_controller.dart) | Mantém o navegador, valida seleção/recentes/biblioteca/encontrados antes de entrar no leitor e abre as telas de configurações |
| Registro na biblioteca/histórico | [`lib/app/controllers/reading_history_recorder.dart`](../../lib/app/controllers/reading_history_recorder.dart) | Encaminha abertura e progresso do leitor para o `ReadingHistory` e cadastra o PDF aberto na biblioteca |

## Ainda planejado

- Arrastar e soltar um `.pdf` em qualquer ponto da janela.
- Miniaturas da primeira página em cache (geradas sob demanda).
- Atalhos para diretórios comuns, como Downloads e Documentos.
- Validação manual do histórico e da seleção de arquivos em iOS.
- Restaurar zoom junto com a página (hoje só a página é retomada).

## Critérios de aceite

- [x] Abrir o app sem documento mostra a Home, não o visualizador vazio.
- [x] "Abrir PDF" bloqueia o app durante a seleção/validação e só entra no visualizador
  com um PDF validado.
- [x] Cancelar a seleção ou falhar na validação permanece na Home com aviso exibido.
- [x] Recentes aparecem após abrir um arquivo e sobrevivem ao reinício do app
  (desktop e Android, SQLite).
- [x] Abrir pelo histórico valida o arquivo e retoma na última página lida.
- [x] Remover item do histórico atualiza a lista e o banco.
- [x] Nenhuma operação de banco roda na thread de UI (isolate do `sqflite_common_ffi`).
- [x] Minha biblioteca, PDFs encontrados e Favoritos aparecem como seções
  empilhadas verticalmente (sem abas) em desktop e mobile.
- [x] Cada seção usa fileira horizontal de cartões quadrados com rolagem sob
  demanda e cantos arredondados configuráveis.
- [x] Favoritos reutilizam os cartões de Minha biblioteca e persistem em
  `is_favorite` no SQLite, sem duplicar registros.
- [x] Diretórios de descoberta persistem no JSON, mantêm ordem/recursividade e
  podem ser adicionados/removidos.
- [x] Descoberta funciona no desktop e no Android, não bloqueia a UI, respeita
  limite, cancelamento, ordem e sobreposição, valida o cabeçalho `%PDF-`, trata
  erros e deduplica contra a biblioteca por caminho/metadados/hash.
- [x] Encontrar um PDF não o adiciona automaticamente à biblioteca.
- [x] No Android a descoberta automática é opcional, pede permissão e exibe controles de busca/estados de acesso.
- [ ] Arrastar e soltar arquivos.
- [ ] Miniaturas, atalhos de diretórios comuns e configurações adicionais.
- [ ] Validação manual no iOS (acesso ao arquivo e SQLite).
