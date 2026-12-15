[← Voltar ao índice](../README.md)

# Módulo Home

> **Status:** 🚧 não implementado — hoje o app abre direto no visualizador.

## Estado atual

O `MaterialApp` usa `initialRoute: "/"` e a rota `/` monta a `PdfViewerPage`.
Não existe tela inicial, biblioteca nem histórico: ao abrir o app, o usuário vê o
estado vazio do visualizador (botão "Selecionar arquivo PDF").

## Proposta

Uma tela inicial leve, com foco em retomar a leitura:

1. **Identidade** — nome **Detium**, ícone e uma frase curta de propósito.
2. **Ação principal** — botão "Abrir PDF" (mesmo `selectAndLoad` da engine).
3. **Arrastar e soltar** — soltar um `.pdf` em qualquer ponto da janela abre o arquivo.
4. **Recentes** — lista dos últimos documentos (nome, caminho, data, miniatura da
   primeira página), com opção de remover da lista.
5. **Acesso às configurações.**

### Esboço de layout

```
┌───────────────────────────────────────────┐
│  Detium                        ⚙️         │
│                                           │
│            [ ícone grande ]               │
│      Leia melhor. Anote. Volte.           │
│                                           │
│           ( Abrir PDF )                   │
│        ou arraste um arquivo aqui         │
│                                           │
│  Recentes                                 │
│  ┌─────────────────────────────────────┐  │
│  │ 📄 livro.pdf            há 2 dias   │  │
│  │ 📄 artigo.pdf           há 1 semana │  │
│  └─────────────────────────────────────┘  │
└───────────────────────────────────────────┘
```

## Requisitos

- Lista de recentes persistida localmente (máx. ~20 itens, sem copiar o arquivo).
- Miniaturas geradas sob demanda e em cache (nunca bloquear a UI).
- Funcionar em desktop, mobile e web (na web, "recente" guarda o último arquivo
  aberto na sessão; sem acesso ao caminho do disco).
- Estado vazio amigável quando não há recentes.

## Critérios de aceite

- [ ] Abrir o app sem documento mostra a Home, não o visualizador vazio.
- [ ] "Abrir PDF" e arrastar-e-soltar levam ao visualizador com o documento carregado.
- [ ] Recentes aparecem após abrir um arquivo e sobrevivem ao reinício do app.
- [ ] Nenhuma operação de disco roda na thread de UI.
