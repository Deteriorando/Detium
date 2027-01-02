# Detium

Leitor de documentos PDF multiplataforma (desktop Linux/Windows e mobile) desenvolvido com **Flutter** e **Dart**. O projeto oferece uma experiência de leitura personalizável, com ferramentas de interação, persistência local e uma arquitetura preparada para evoluir em diferentes plataformas.

> **Status:** Versão **1.0.0** publicada. O aplicativo está pronto para uso nas plataformas suportadas, com atualização automática no Android, Linux e Windows.

## Funcionalidades implementadas

- **Home** com seções empilhadas de **Minha biblioteca**, **PDFs encontrados**, **Favoritos** e **Recentes**, com fileiras horizontais de cartões e cantos arredondados configuráveis.
- **Biblioteca e favoritos** persistidos em SQLite, com deduplicação por caminho/metadados/hash e remoção segura.
- **Histórico de leitura** em SQLite: retoma a última página lida, mantém até 20 recentes e grava o progresso com debounce.
- **Descoberta de PDFs**:
  - busca manual no desktop (diretórios configurados) e no Android;
  - busca automática opcional no Android, Linux e Windows, com permissão de armazenamento no Android;
  - resultados temporários que só entram na biblioteca por ação explícita.
- **Visualização** com `pdfrx` (PDFium), cache de páginas limitado a 64 MB e retomada de página.
- **Ferramentas do leitor**: mover (*pan*), selecionar texto, **desenhar livremente com lápis e borracha**, zoom de 100% a 300% e navegação entre páginas.
- **Seleção de texto avançada**: seleção por palavra/linha/parágrafo, alças configuráveis (circular, triangular ou quadrada) e menu de contexto próprio com cópia, marcação e anotação.
- **Anotações de texto nomeadas**, com painel lateral no desktop e folha inferior no mobile; persistência em JSON.
- **Marcações de texto (marca-texto)** livres e vinculadas às anotações, com escolha de cor e geometria repintada sobre o PDF em qualquer zoom; persistência em JSON.
- **Desenhos** (traço livre e borracha) persistidos em JSON e barra de pintura que aparece apenas com a ferramenta **Desenhar** ativa.
- **Configurações em duas abas**:
  - **Geral**: tema claro/escuro/sistema, cor de destaque, arredondamento dos cartões, busca automática de PDFs, diretórios de pesquisa (desktop), atualizações, depuração e restaurar padrões;
  - **Sobre**: versão instalada, criador e texto informativo editável.
- **Configurações do visualizador**: ferramenta inicial, painel de anotações, seleção avançada, menu de contexto, rolagem com o mouse, cor do marca-texto, posição da barra de pintura no mobile, alças de seleção, transparência e desfoque das camadas.
- **Atualização automática** (Android, Linux e Windows; não cobre iOS): verificação no GitHub, notificação, download com progresso e instalação.
- **Identidade visual** própria, com novo ícone aplicado em Android, Linux, Windows, iOS e macOS.

## Plataformas

O projeto tem como alvo as seguintes plataformas:

- Desktop: Linux e Windows
- Mobile: Android e iOS (a atualização automática não está disponível no iOS)

A versão web foi descontinuada e não faz parte do escopo do projeto.

## Tecnologias e dependências

| Tecnologia | Finalidade |
|---|---|
| Flutter | Interface multiplataforma |
| Dart | Linguagem de programação |
| pdfrx (PDFium) | Renderização dos documentos PDF |
| material_ui | Componentes visuais Material |
| sqflite / sqflite_common_ffi | Persistência de biblioteca e histórico em SQLite |
| file_picker / path_provider | Seleção de arquivos, pastas e diretório de suporte |
| http / crypto | Verificação de releases, download e hash SHA-256 |
| permission_handler / device_info_plus | Permissão de armazenamento no Android |
| local_notifier / flutter_local_notifications / open_filex | Notificações e instalação de atualizações |

## Requisitos

- Flutter 3.50 ou superior.
- Dart 3.14 ou superior.

## Executando o projeto

Instale as dependências:

```bash
flutter pub get
```

Execute no Linux:

```bash
flutter run -d linux
```

Execute no Windows (em um host Windows com o toolchain configurado):

```bash
flutter run -d windows
```

Execute em um dispositivo Android/iOS conectado:

```bash
flutter run -d <device>
```

## Verificação e testes

Analise o código:

```bash
flutter analyze
```

Execute os testes:

```bash
flutter test
```

## Estrutura do projeto

```text
lib/
├── main.dart                         # Ponto de entrada da aplicação
├── app/
│   ├── app.dart                      # MaterialApp (DetiumApp) e composição das features
│   ├── app_theme.dart                # Tema claro/escuro e modo de tema
│   └── controllers/                  # Navegação, orquestração de anotações/marcações,
│                                     # histórico, bindings de preferências e diálogo de atualização
├── core/
│   ├── database/                     # Abertura e schema do SQLite compartilhado
│   ├── files/                        # Hash SHA-256 e normalização de caminhos
│   ├── memory/                       # Liberação de memória nativa (Linux/glibc)
│   ├── platform/                     # Detecção central desktop/mobile e capacidades
│   ├── storage/                      # Escrita atômica dos JSONs
│   └── widgets/                      # Overlays, mensagens e avisos genéricos
├── mobile/                           # Apresentação e adaptadores exclusivos de celular
│   ├── annotations/
│   └── platform/
└── features/
    ├── annotations/                  # Anotações de texto (JSON no desktop/mobile)
    ├── discovery/                    # Descoberta manual e busca automática de PDFs
    ├── drawing/                      # Desenho livre e borracha (JSON)
    ├── history/                      # Histórico de leitura (SQLite)
    ├── home/                         # Home, seções e cartões
    ├── library/                      # Biblioteca e favoritos (SQLite)
    ├── markings/                     # Marcações/marca-texto (JSON)
    ├── settings/                     # Preferências e telas de configuração (JSON)
    ├── update/                       # Verificação, download e instalação de atualizações
    └── viewer/                       # Leitor, seleção, performance, barra e renderização
        ├── data/
        ├── domain/
        └── presentation/

test/                                 # Testes espelhando lib/ (app, core, features, mobile)
docs/                                 # Documentação técnica
```

## Documentação

A documentação técnica está localizada no diretório [`docs/`](docs/README.md).
Para gerar builds locais ou pelo GitHub Actions, veja o
[Guia de builds e GitHub Actions](docs/dev/builds.md).

Ela contém informações sobre arquitetura, renderização, concorrência, gerenciamento de memória e especificações da interface, incluindo as [anotações de texto](docs/doc_app/ux_annotations.md), as [marcações de texto](docs/doc_app/ux_markings.md), as [configurações](docs/doc_app/ux_settings.md) e suas implementações ([anotações](docs/doc_architecture/annotations.md), [marcações](docs/doc_architecture/markings.md), [configurações](docs/doc_architecture/settings.md) e [descoberta de PDFs](docs/doc_architecture/discovery.md)).

## Licença

Este projeto está sob a licença [MIT](LICENSE).

© 2026 Deteriorando
