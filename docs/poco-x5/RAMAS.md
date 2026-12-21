# Ramas, PRs y CI

Decisión: [decisions/0004-ramas-main-test-dev.md](decisions/0004-ramas-main-test-dev.md).

## Las ramas

```
upstream/main (tiann/iDroid)
      │  chore/sync-upstream-AAAAMMDD  (merge commit)
      ▼
feature/NNN-…  fix/NNN-…  perf/NNN-…  docs/…  chore/…  ci/…
      │  PR + squash
      ▼
     dev   ── integración: siempre compila y pasa el CI
      │  PR + merge commit
      ▼
     test  ── se prueba en el Poco X5 5G (logs, medidas) antes de darlo por bueno
      │  PR + merge commit
      ▼
     main  ── estable: lo que funciona en el teléfono; se etiqueta (v0.11.0-poco.1, …)

hotfix/…  sale de main y va por PR a main; después se lleva también a dev.
```

| Rama | Para qué | Entra por | Método de merge |
| --- | --- | --- | --- |
| `main` | Estable, probado en el teléfono | PR desde `test` o `hotfix/*` | merge commit |
| `test` | Validación en el Poco | PR desde `dev` o `hotfix/*` | merge commit |
| `dev` | Integración, rama por defecto en GitHub | PR desde `feature/*`, `fix/*`, `perf/*`, `docs/*`, `chore/*`, `ci/*`, `hotfix/*` | squash (sync de upstream: merge commit) |
| `feature/NNN-slug` | Algo nuevo, con spec NNN | — | — |
| `fix/NNN-slug` | Arreglo, con spec NNN | — | — |
| `perf/NNN-slug` | Optimización medida, con spec NNN | — | — |
| `docs/slug`, `chore/slug`, `ci/slug` | Documentación, mantenimiento, CI | — | — |

Por qué squash hacia `dev`: cada feature queda como un commit limpio en `dev`. Por qué merge
commit en las promociones (`dev→test→main`) y en el sync de upstream: si se aplastaran, las
ramas tendrían historias distintas y cada promoción o sync daría conflictos.

## Lo que GitHub hace cumplir (`scripts/poco-x5/github-setup.sh`)
- `dev`, `test` y `main`: solo por PR, con los 6 checks del CI en verde, sin force-push ni
  borrado, con las conversaciones del PR resueltas. No se exige aprobación de otra persona
  (eres el único desarrollador y GitHub no deja aprobar tu propio PR).
- El check **Branch flow** rechaza un PR que se salte un paso (p. ej. `feature/*` → `main`).
- Las ramas se borran solas al hacer merge.
- Los workflows de upstream están desactivados en el fork (necesitan un Mac, claves de
  OpenAI o publican su web). Sus archivos se quedan, para que traer upstream no dé conflictos.

## El CI (`.github/workflows/poco-x5-ci.yml`, ~5 min)
| Check | Qué hace |
| --- | --- |
| Branch flow | Origen y destino del PR permitidos |
| Hygiene | Tests de scripts de upstream y nuestros, shellcheck, `check-pr-hygiene.py` (firma DCO, SPDX, serie de parches de GPU), `check_commits.py` (commits con `EN:` y `ES:`) |
| ikernel | Compila `ikernel` con NDK 29; queda como artefacto descargable 14 días |
| Host tests build | Compila los tests de host |
| fwprep | `go vet` y `go test` de `tools/fwprep` |
| Host tests (arm64) | Ejecuta los tests de host en un runner ARM64 |

Lo que el CI **no** puede hacer (no hay Mac ni teléfono en GitHub): compilar las piezas de
iOS, el APK completo o la GPU, ni probar en el Poco. Eso se hace en `test`, a mano, con los
scripts de `scripts/poco-x5/`.

## Comandos

### Una sola vez: crear las ramas y configurar GitHub
```sh
cd ~/Escritorio/shit/IDROID
git fetch --multiple origin upstream
git branch -m poco-x5 dev                 # nuestra rama de trabajo pasa a ser dev
git push -u origin dev
git branch test origin/main               # test y main empiezan donde está main hoy
git push -u origin test
git branch --set-upstream-to=origin/main main
scripts/poco-x5/github-setup.sh           # workflows, ajustes, etiquetas, reglas, dev por defecto
gh repo set-default estebantkb/iDroid      # ¡importante! si no, gh pr create puede abrir el PR en tiann/iDroid
git config commit.template scripts/poco-x5/commit-template.txt   # plantilla EN/ES para git commit
```

### Cada tarea (feature, fix, perf)
```sh
scripts/poco-x5/new-branch.sh perf 003 frame-threads-a78   # → perf/003-frame-threads-a78 desde dev
# ... spec, test en rojo, código, test en verde, prueba en el teléfono ...
git add -p
git commit -s          # abre la plantilla: asunto + secciones EN: y ES:
git push -u origin perf/003-frame-threads-a78
gh pr create --base dev --template poco-x5.md --label area/perf --label spec
gh pr checks --watch                       # esperar el CI
gh pr merge --squash                       # o --auto --squash para que se haga al pasar el CI
git switch dev && git pull
```

### Promover a test (para probar en el teléfono) y a main
```sh
gh pr create --base test --head dev --title "Promote dev to test ($(date +%F))" --body "Qué entra: ..."
gh pr checks --watch && gh pr merge --merge
# probar en el Poco: collect-logs.sh, gpu_floor.py, medidas → docs/poco-x5/baseline/
gh pr create --base main --head test --title "Release $(date +%F)" --body "Probado en el Poco: ..."
gh pr checks --watch && gh pr merge --merge
git fetch origin && git tag -a v0.11.0-poco.1 origin/main -m "..." && git push origin v0.11.0-poco.1
```

### Traer cambios de tiann/iDroid (cada semana, y antes de abrir una spec)
```sh
scripts/poco-x5/sync-upstream.sh --push    # rama chore/sync-upstream-AAAAMMDD + PR a dev
gh pr checks --watch && gh pr merge --merge   # ¡merge, no squash!
```

### Hotfix (algo roto en main)
```sh
scripts/poco-x5/new-branch.sh hotfix arregla-x   # desde main
git commit -s ... && git push -u origin hotfix/arregla-x
gh pr create --base main --template poco-x5.md   # y luego otro PR de hotfix/arregla-x a dev
```

### Proponer algo a upstream
Rama desde `upstream/main` (no desde `dev`), solo con el cambio general, en inglés, y PR a
`tiann/iDroid` con su plantilla (`.github/PULL_REQUEST_TEMPLATE.md`).
```sh
git switch --no-track -c up/gpu-algo upstream/main
git cherry-pick -x <commit>
git push -u origin up/gpu-algo
gh pr create --repo tiann/iDroid --base main
```
