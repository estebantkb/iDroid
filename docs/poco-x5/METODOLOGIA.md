# Cómo trabajamos en la adaptación al Poco X5 5G

Este documento es la guía de desarrollo de **nuestra** adaptación (ramas `dev`, `test`, `main`). Las reglas del
proyecto original (`AGENTS.md`, `CONTRIBUTING.md`) siguen valiendo y mandan sobre esto.

## El método: SDD + TDD + medición

Elegimos una combinación en lugar de un solo método, porque el proyecto tiene tres tipos de
trabajo distintos:

| Tipo de trabajo | Método | Por qué |
| --- | --- | --- |
| Decidir *qué* cambiar (GPU, CPU, memoria) | **SDD**, Spec-Driven Development | Cada cambio toca un sistema enorme (kernel, GPU, firmware). Escribir primero el problema, la evidencia y el criterio de aceptación evita programar a ciegas y deja rastro de por qué se hizo. |
| Cambiar código con lógica comprobable | **TDD**, Test-Driven Development | El proyecto ya tiene arneses: `tests/host/` (unitarios de ikernel en el móvil), `gpu/tests/`, `tests/guest/`, `tests/abi/`, `scripts/test_*.py`. Test rojo → código → verde → refactor. |
| Optimizar rendimiento | **Medición** (benchmark antes/después) | En rendimiento, un test de "pasa/no pasa" no basta: hay que medir. Sin un número de antes y otro de después, una optimización no se acepta. |

No usamos un "ODD" formal; lo que más se le parece aquí es la parte de medición: definir de
antemano qué número tiene que mejorar.

## El ciclo de cada cambio

1. **Spec.** Copia `specs/000-plantilla.md` → `specs/NNN-tema.md`. Rellena problema, evidencia
   (logs, números), hipótesis, criterio de aceptación y plan de pruebas. Estado `propuesta`.
2. **Rama.** `scripts/poco-x5/new-branch.sh feature|fix|perf NNN tema` (sale de `dev`).
3. **Test primero.** Escribe el test (o el script de medición) que hoy falla o da el número
   malo. Haz commit de él solo si el arnés lo admite en rojo; si no, en el mismo commit que el arreglo.
4. **Código mínimo** hasta que el test pase. Después refactoriza con el test en verde.
5. **Prueba en el teléfono real**: `scripts/poco-x5/collect-logs.sh NNN` y, si es GPU,
   `python3 -I scripts/poco-x5/gpu_floor.py`. Guarda el resumen (no los logs crudos) en
   `baseline/`.
6. **Commit firmado y bilingüe** (`git commit -s`, ver "Commits" abajo).
7. **PR a `dev`** con `gh pr create --base dev --template poco-x5.md`; el CI tiene que
   pasar; merge con squash. La spec pasa a `hecha` con el resultado medido. Después `dev → test`
   (se prueba en el teléfono) y `test → main` ([RAMAS.md](RAMAS.md)).
8. **¿Es general?** Si el arreglo sirve a más teléfonos (casi siempre en GPU), se propone a
   `tiann/iDroid` desde una rama basada en `upstream/main`, con su plantilla de PR.

## Commits

Cada commit dice con claridad qué se hizo, **en inglés y en español** (el CI lo comprueba con
`scripts/poco-x5/check_commits.py` en los PR hacia `dev`). La plantilla
`scripts/poco-x5/commit-template.txt` se activa una vez con
`git config commit.template scripts/poco-x5/commit-template.txt`.

```
gpu: pin the hottest frame threads on 2 P-core SoCs        ← asunto en inglés, ≤ 72, presente

EN: Why and what, in English. What was measured or tested.  ← qué y por qué

ES: Por qué y qué, en español. Qué se midió o probó.       ← lo mismo, en español

Refs: docs/poco-x5/specs/003-hilos-de-frame-en-los-a78.md  ← opcional
Signed-off-by: Nombre <correo>                              ← lo pone git commit -s
```

- Asunto con el formato del proyecto: `área: qué hace` (`gpu:`, `kernel:`, `app:`, `fwprep:`,
  `docs:`, `ci:`, `poco-x5:` para nuestras herramientas).
- Un commit, un cambio lógico. Tests y código del mismo cambio, juntos.
- Al proponer algo a tiann/iDroid, el mensaje va solo en inglés (su convención): se quita la
  sección `ES:` al hacer `cherry-pick`.
- Los merges de sincronización con upstream no se comprueban (los commits de upstream son suyos).

## Definición de "hecho"

- Spec actualizada con el resultado real.
- Tests nuevos o actualizados, en verde: los nuestros (`python3 -I scripts/poco-x5/test_gpu_floor.py`)
  y los del área tocada.
- Probado en el Poco X5 5G, con evidencia en `baseline/`.
- Cabecera `SPDX-License-Identifier` en cada archivo nuevo y `Signed-off-by` en cada commit.
- Nada de Apple en el repositorio: ni firmware, ni librerías, ni logs con rutas de datos privados.
- Sin interruptores "si es un Poco" en el código, salvo que la spec demuestre que un arreglo
  general no es posible.

## Ramas
`main` (estable) ← `test` (probado en el teléfono) ← `dev` (integración) ← `feature/*`, `fix/*`,
`perf/*`, `docs/*`, `chore/*`, `ci/*`. Upstream entra en `dev` por `chore/sync-upstream-*`.
Todo por PR y con el CI en verde. Detalle y comandos: [RAMAS.md](RAMAS.md).

## Idioma

- Documentación de la adaptación (`docs/poco-x5/`): español.
- Código, comentarios, commits y todo lo que pueda ir a upstream: inglés, como el proyecto.

## Qué no hacer

- Commitear `work/` o `build/` (están en `.gitignore`; ahí van logs crudos y compilaciones).
- Publicar un APK modificado sin cambiar nombre, paquete e icono (`TRADEMARKS.md`).
- Mencionar al mantenedor de upstream para pedir revisión (`AGENTS.md`).
