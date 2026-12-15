# Detium

Leitor de documentos PDF multiplataforma desenvolvido com **Flutter** e **Dart**. O projeto tem como objetivo oferecer uma experiência de leitura personalizável, com ferramentas de interação e uma arquitetura preparada para evoluir em diferentes plataformas.

> **Status:** Em desenvolvimento. A versão atual permite abrir e navegar por documentos PDF. Outras funcionalidades fazem parte do escopo planejado e estão descritas na documentação.

## Funcionalidades implementadas

- Abertura de documentos PDF por meio do seletor de arquivos, em desktop, dispositivos móveis e web.
- Visualização de documentos utilizando `syncfusion_flutter_pdfviewer`.
- Suporte a arquivos locais e carregamento por bytes na web.
- Barra de ferramentas flutuante com efeito de vidro (*backdrop blur*).
- Ferramenta de movimentação da página (*pan*).
- Seleção de texto.
- Controle de zoom entre 100% e 300%, com botões de ajuste e opção de redefinição.
- Navegação entre páginas, com indicador da página atual e do total de páginas.

## Plataformas

O projeto contempla as seguintes plataformas:

- Android
- Linux
- Windows
- Web

## Tecnologias e dependências

| Tecnologia | Finalidade |
|---|---|
| Flutter | Interface multiplataforma |
| Dart | Linguagem de programação |
| Syncfusion PDF Viewer | Visualização de documentos PDF |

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

Execute na web:

```bash
flutter run -d chrome
```

Execute em um dispositivo conectado:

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
├── main.dart                 # Ponto de entrada da aplicação
├── myapp.dart                # Configuração do MaterialApp
├── pages/                    # Telas da aplicação
├── providers/                # Gerenciamento e distribuição de estado
├── render/                   # Motor e visualização de PDF
├── tools/
│   └── toolbar/              # Barra de ferramentas e seus componentes
└── config/                   # Configurações da aplicação

docs/                         # Documentação técnica
```

## Documentação

A documentação técnica está localizada no diretório [`docs/`](docs/README.md).

Ela contém informações sobre arquitetura, renderização, concorrência, gerenciamento de memória e especificações da interface.

## Licença

Este projeto está sob a licença [MIT](LICENSE).

© 2026 Arthur Machado.