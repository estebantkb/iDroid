# Changelog / Registro de cambios

Versions of the Poco X5 5G adaptation are tagged on `main` as `vUPSTREAM-poco.N`
(e.g. `v0.11.0-poco.1`). Each entry in English and Spanish.
Las versiones de la adaptación se etiquetan en `main` como `vUPSTREAM-poco.N`. Cada entrada en
inglés y en español.

## Unreleased / Sin publicar

### Added / Añadido
- EN: Development setup for the Poco X5 5G: scripts (`scripts/poco-x5/`), methodology,
  specs 001–005, branch flow `main ← test ← dev ← feature/*`, the fork's CI and GitHub rulesets,
  bilingual commit check, review of other iDroid adaptations.
- ES: Entorno de desarrollo para el Poco X5 5G: scripts, metodología, specs 001–005, flujo de
  ramas `main ← test ← dev ← feature/*`, CI propio y reglas de GitHub, comprobación de commits
  bilingües, revisión de otras adaptaciones de iDroid.

### Found / Encontrado
- EN: With upstream v0.11.0 the Adreno 619 draws with Turnip (upstream #3061). Frame threads are
  not pinned to the A78 cores; `FJCVTZS`/SHA3 trap on every use; Turnip runs without UBWC.
- ES: Con la v0.11.0 de upstream la Adreno 619 dibuja con Turnip (#3061). Los hilos de fotograma
  no se fijan a los A78; `FJCVTZS`/SHA3 provocan una trampa en cada uso; Turnip va sin UBWC.
