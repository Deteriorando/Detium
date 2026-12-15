[← Voltar ao índice](../README.md)

# Módulo de Configurações, Sobre e Doações

> **Status:** 🚧 não implementado — as preferências descritas aqui são a visão de produto.

O módulo de configurações organiza as preferências do usuário de maneira limpa por meio de categorias indexadas em listas verticais bem espaçadas.

Na seção de aparência, o usuário pode gerenciar o tema do aplicativo e ativar o Modo Escuro Verdadeiro, que aplica uma inversão inteligente de cores no PDF para transformar páginas claras em escuras, preservando as cores originais de imagens e gráficos. Na seção mobile, o usuário define o estilo de ativação das ferramentas entre o menu em leque ou o carrossel por arraste.

A tela de encerramento do escopo amarra a identidade do projeto com foco na comunidade e sustentabilidade do desenvolvimento de software de código aberto.
A seção "Sobre" apresenta cartões visuais do desenvolvedor com links diretos para o repositório do GitHub e portfólio profissional. A seção de "Doações" elimina intermediários financeiros burocráticos ao implementar no desktop um gerador dinâmico de QR Code para Pix, acompanhado de um botão de cópia instantânea da chave textual para a área de transferência do sistema.

## 🛠️ Configurações (Settings Feature)

- **Interface:** lista vertical bem espaçada indexada por categorias.
- **Gerenciamento de Tema:** ativação de Modo Escuro Verdadeiro. Aplica inversão
  inteligente de cores via matriz no PDF para escurecer páginas claras, preservando
  o array de bytes original de imagens e gráficos.
- **Ferramenta padrão:** escolher entre "mover" (pan) e "selecionar texto" ao abrir
  um documento — hoje fixa em `PdfTool.pan`.
- **Preferências Mobile:** chave seletora para alternar o modo de ativação das
  ferramentas (Leque vs Carrossel).

## 📄 Sobre e Doações (About Feature)

- **Seção Sobre:** cards visuais expondo o perfil do desenvolvedor com redirecionamento
  direto (links) para o repositório no GitHub e portfólio.
- **Seção Doações (Desktop):** implementação de um gerador dinâmico de QR Code para
  transações Pix via string textual, acompanhado de botão para cópia instantânea da
  chave para a área de transferência do sistema (*Clipboard*).

## Notas de implementação

- As preferências devem ser persistidas localmente (por exemplo, com
  `shared_preferences`) e expostas por um `SettingsProvider`/`ChangeNotifier`.
- O Modo Escuro Verdadeiro é uma **transformação visual** no documento, separada do
  tema claro/escuro da interface — o tema da UI é responsabilidade do `ThemeData`
  do app.
- Onde o recurso não fizer sentido na plataforma (Pix/QR Code na web), a seção é
  ocultada.
