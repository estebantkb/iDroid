# 0002 — Fork y ramas

- **Fecha:** 2026-12-21 · **Estado:** sustituida por [0004](0004-ramas-main-test-dev.md) (el fork sigue igual; cambian las ramas)

## Decisión
- Fork en `github.com/estebantkb/iDroid`; `upstream` = `tiann/iDroid`.
- `main` es espejo exacto de upstream; nuestro trabajo vive en `poco-x5` y ramas cortas.
- `scripts/poco-x5/sync-upstream.sh` trae upstream y lo fusiona en `poco-x5`.
- Lo general se propone a upstream desde ramas basadas en `main`.

## Consecuencias
Fusionar con frecuencia (semanal) para que los conflictos sean pequeños: upstream cambia a
diario.
