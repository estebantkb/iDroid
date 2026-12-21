# 0004 — Ramas main / test / dev / feature y CI propio

- **Fecha:** 2026-12-21 · **Estado:** aceptada · **Sustituye a:** [0002](0002-fork-y-ramas.md)

## Contexto
El esquema de 0002 (`main` = espejo de upstream, todo nuestro en `poco-x5`) no separaba lo que
está en desarrollo de lo probado en el teléfono, ni tenía CI que funcionara en el fork: los
workflows de upstream necesitan un Mac `xcode-27`, claves de OpenAI o publican su web.

## Decisión
- Ramas `main` (estable) ← `test` (validado en el Poco) ← `dev` (integración, rama por
  defecto) ← ramas cortas `feature/NNN-*`, `fix/NNN-*`, `perf/NNN-*`, `docs/*`, `chore/*`,
  `ci/*`, y `hotfix/*` desde `main`.
- Upstream ya no tiene rama espejo: se usa `upstream/main` (remoto) y entra en `dev` por PR
  desde `chore/sync-upstream-AAAAMMDD`, con merge commit.
- Features a `dev` con squash; promociones y syncs con merge commit (nunca rebase).
- CI propio `.github/workflows/poco-x5-ci.yml` que reutiliza los scripts de upstream; los
  workflows de upstream se desactivan en GitHub sin borrar sus archivos.
- Reglas de GitHub (rulesets) como código en `scripts/poco-x5/github-setup.sh`.

## Consecuencias
- Nada llega a `main` sin pasar por el teléfono (`test`).
- `main` deja de ser igual a upstream; para proponer algo a upstream, rama desde `upstream/main`.
- El CI no cubre lo que necesita Mac o teléfono: eso sigue siendo prueba manual en `test`.
- Detalle y comandos: [../RAMAS.md](../RAMAS.md).
