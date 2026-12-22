# Detium — Documentação

Seja muito bem-vindo à documentação oficial do **Detium**! 🚀

Este projeto tem como objetivo ser uma boa opção de leitura em PDF para desktop
(Linux e Windows) e mobile, gratuito e de código aberto. Outra coisa que preciso
deixar claro é que este projeto também tem a pretensão de ser um projeto de carreira.

## Visão geral

Muitas pessoas vão falar que já existem ferramentas parecidas ou iguais a um leitor de PDF, porém, este projeto tem um diferencial: ele será focado em trazer ferramentas que melhorem a leitura de um usuário, além de trazer customização também para a interface do programa. Já pensamos em algumas ferramentas diferentes para trazer este projeto, além do básico, como desenhar, marcação, zoom, lupa, e etc.

> A versão web foi descontinuada: o escopo atual do projeto é desktop (Linux e
> Windows) e mobile.

## 📚 Índice

### 📱 Interface do Flutter
- [Módulo Home](doc_app/ux_home.md) — ✅ biblioteca, descoberta (desktop), favoritos e recentes; desktop Linux/Windows e Android
- [Visualizador PDF & Ferramentas](doc_app/ux_viewer.md) — ✅ MVP implementado, com alças de seleção mobile e parágrafos
- [Anotações de texto](doc_app/ux_annotations.md) — ✅ implementado (JSON local)
- [Marcações de texto](doc_app/ux_markings.md) — ✅ marcação livre e vinculada (JSON local)
- [Configurações](doc_app/ux_settings.md) — ✅ telas do app e do visualizador, incluindo cartões e alças mobile
- [Concorrência e Isolates](doc_app/concurrency.md)

### ⚙️ Renderização
- [Renderizador de PDF](doc_render/renderer.md)
- [Tratamento de Memória](doc_render/memory_manager.md)
- [Concorrência e Isolates](doc_render/concurrency.md)

### 🪛 Arquitetura
- [Feature-first](doc_architecture/feature_first.md)
- [Adaptação para Mobile](doc_architecture/mobile.md)
- [Sistema de anotações — implementação](doc_architecture/annotations.md)
- [Sistema de marcações — implementação](doc_architecture/markings.md)
- [Biblioteca e favoritos — implementação](doc_architecture/library.md)
- [Descoberta de PDFs — implementação](doc_architecture/discovery.md)
- [Configurações — implementação](doc_architecture/settings.md)

### 🔧 Desenvolvimento
- [Guia de desenvolvimento](dev/setup.md) — ambiente, comandos, convenções

### 📦 Notas de versão
- [Detium 0.6.0](release-notes/0.6.0.md)
- [Detium 0.4.0](release-notes/0.4.0.md)

### 📝 Notas
- [Problemas encontrados](Problemas.md)
- [Ideias e estudos futuros](ideias.md)

---

> **Legenda:** ✅ implementado · 🚧 planejado/documentação da visão de produto ·
> 📝 guia de referência.
>
> As páginas marcadas com 🚧 descrevem o comportamento pretendido; o que já existe
> está listado em cada página, principalmente no
> [Visualizador](doc_app/ux_viewer.md).
