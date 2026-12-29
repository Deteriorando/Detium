# Detium

Leitor de documentos PDF multiplataforma (desktop Linux/Windows e mobile) desenvolvido com **Flutter** e **Dart**. O projeto tem como objetivo oferecer uma experiência de leitura personalizável, com ferramentas de interação e uma arquitetura preparada para evoluir em diferentes plataformas.

> **Status:** Em desenvolvimento. A versão atual permite abrir e navegar por documentos PDF. Outras funcionalidades fazem parte do escopo planejado e estão descritas na documentação.

## Funcionalidades implementadas

- Abertura de documentos PDF por meio do seletor de arquivos, em desktop (Linux e Windows) e dispositivos móveis.
- Visualização de documentos utilizando `pdfrx` (PDFium), com cache de páginas limitado a 64 MB.
- Suporte a arquivos locais.
- Fechamento de documento pela seta de voltar, liberando página e cache.
- Barra de ferramentas flutuante com efeito de vidro (*backdrop blur*).
- Ferramenta de movimentação da página (*pan*).
- Seleção de texto.
- Anotações de texto nomeadas, com painel lateral no desktop e folha inferior no mobile, cards por documento, remoção pelo card e navegação à página salva; persistência em JSON no desktop/mobile.
- Marcações de texto (marca-texto) em dois modos: livres, criadas por botão/menu sem anotação, e vinculadas às anotações; geometria persistida em JSON e repintada sobre o PDF em qualquer zoom.
- Tela de configurações gerais do app (tema claro/escuro/sistema e cor de destaque) e tela separada de configurações do visualizador (ferramenta inicial, painel de anotações e cor do marca-texto), aberta pelo botão de configuração no próprio leitor ou por atalho nas configurações; persistidas em JSON.
- Controle de zoom entre 100% e 300%, com botões de ajuste e opção de redefinição.
- Navegação entre páginas, com indicador da página atual e do total de páginas.

## Plataformas

O projeto tem como alvo as seguintes plataformas:

- Desktop: Linux e Windows
- Mobile: Android e iOS

A versão web foi descontinuada e não faz parte do escopo do projeto.

## Tecnologias e dependências

| Tecnologia | Finalidade |
|---|---|
| Flutter | Interface multiplataforma |
| Dart | Linguagem de programação |
| pdfrx (PDFium) | Renderização dos documentos PDF |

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
│   └── controllers/                  # Navegação, orquestração de anotações/marcações e histórico
├── core/
│   ├── database/                     # Abertura do SQLite compartilhado
│   ├── memory/                       # Liberação de memória nativa (Linux/glibc)
│   ├── platform/                     # Detecção central desktop/mobile
│   ├── storage/                      # Escrita atômica dos JSONs
│   └── widgets/                      # Overlays e mensagens genéricas
├── mobile/                           # Apresentação e adaptadores exclusivos de celular
│   ├── annotations/
│   └── platform/
└── features/
    ├── annotations/                  # Anotações de texto (JSON no desktop/mobile)
    ├── markings/                     # Marcações/marca-texto (JSON no desktop/mobile)
    ├── settings/                     # Tema, cor de destaque e preferências (JSON)
    ├── history/                      # Histórico de leitura (SQLite)
    ├── home/                         # Home e livros recentes
    └── viewer/                       # Leitor, seleção, performance e toolbar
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

Ela contém informações sobre arquitetura, renderização, concorrência, gerenciamento de memória e especificações da interface, incluindo as [anotações de texto](docs/doc_app/ux_annotations.md), as [marcações de texto](docs/doc_app/ux_markings.md) e suas implementações ([anotações](docs/doc_architecture/annotations.md) e [marcações](docs/doc_architecture/markings.md)).

## Licença

Este projeto está sob a licença [MIT](LICENSE).

© 2026 Deteriorando