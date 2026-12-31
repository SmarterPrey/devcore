---
type: home
updated: 2026-12-23
tags: [home]
---

# Trellis

Trellis is a working example of how an enterprise DevOps team runs its agentic infrastructure from one repository and one pipeline. This vault is the team's knowledge base: it opens and edits in Obsidian, and assistants read the same notes through the devops-content MCP server.

## Start here

- [[Agentic infrastructure overview]]: what is deployed and how the parts fit.
- [[Deployment pipeline]]: the one workflow that builds and deploys every part.

## How we work

- [[Trunk-based development]]
- [[Issues, sprints and change requests]]
- [[Dependency gate]]
- [[Releasing to production]]
- [[VS Code Configuration Management]]
- [[VS Code Protection Options]]
- [[GitHub Actions Protection Options]]

## Why it is this way

- [[Decisions]]: each decision and what was weighed in making it.

## Research

Product research notes are in `Product Catalog`. Drawings are in `Excalidraw`.

## Editing this vault

Notes are Markdown files in the repository. A change reaches assistants the same way code does: a pull request into `main` syncs the notes to the dev stage, and a release syncs them to production. See [[Releasing to production]].
