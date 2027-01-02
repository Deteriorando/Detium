# Detium — Documentação

O **Detium** é um leitor de PDF gratuito e de código aberto para desktop (Linux
e Windows) e mobile. É também um projeto de carreira.

## Visão geral

Já existem muitos leitores de PDF. O diferencial do Detium é o foco em
ferramentas que melhoram a leitura e na personalização da interface. O projeto
já conta com desenho livre com borracha, marcações de texto, anotações, zoom,
biblioteca, histórico, busca de PDFs e atualização automática; a lupa e outros
recursos de estudo seguem como ideias futuras.

> A versão web foi descontinuada: o escopo atual do projeto é desktop (Linux e
> Windows) e mobile.

## 📚 Índice

### 📱 Interface do Flutter
- [Módulo Home](doc_app/ux_home.md) — ✅ biblioteca, descoberta/busca automática (Android, Linux e Windows), favoritos e recentes
- [Visualizador PDF & Ferramentas](doc_app/ux_viewer.md) — ✅ leitor com seleção avançada, alças configuráveis, desenho/borracha, zoom e páginas
- [Anotações de texto](doc_app/ux_annotations.md) — ✅ implementado (JSON local)
- [Marcações de texto](doc_app/ux_markings.md) — ✅ marcação livre e vinculada (JSON local)
- [Configurações](doc_app/ux_settings.md) — ✅ abas Geral e Sobre, configurações do visualizador, transparência/desfoque e atualizações
- [Concorrência na interface](doc_app/concurrency.md)

### ⚙️ Renderização
- [Renderizador de PDF](doc_render/renderer.md)
- [Tratamento de Memória](doc_render/memory_manager.md)
- [Concorrência na renderização](doc_render/concurrency.md)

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
- [Builds e GitHub Actions](dev/builds.md) — build local e geração/publicação
  manual de artefatos para Android, Linux e Windows

### 📦 Notas de versão
- [Detium 1.0.0](release-notes/1.0.0.md)
- [Detium 0.9.0](release-notes/0.9.0.md)
- [Detium 0.8.0](release-notes/0.8.0.md)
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
