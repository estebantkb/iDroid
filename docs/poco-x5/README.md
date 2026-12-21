# iDroid para el Poco X5 5G

Adaptación y optimización de [iDroid](https://github.com/tiann/iDroid) para el Poco X5 5G
(Snapdragon 695, Adreno 619). Fork: `github.com/estebantkb/iDroid`. Ramas `main` ← `test` ← `dev` ← `feature/*`
([RAMAS.md](RAMAS.md)).

## Estado (2026-12-21, v0.11.0)
- ✅ Fork, estructura y scripts listos; ramas `main`/`test`/`dev`, CI y reglas de GitHub ([RAMAS.md](RAMAS.md)).
- ✅ CPU, kernel, memoria y almacenamiento cumplen los requisitos ([device.md](device.md)).
- ✅ Compilación desde fuente en Linux comprobada (`ikernel` con NDK 29).
- ✅ GPU: con la v0.11.0 iOS dibuja por GPU con Turnip (upstream #3061 resolvió la
  [spec 002](specs/002-adreno-619-storage16.md)).
- ⏳ Rendimiento: los hilos de fotograma no se fijan a los A78 → [spec 003](specs/003-hilos-de-frame-en-los-a78.md) (medir primero).

## Empezar a trabajar
```sh
. scripts/poco-x5/env.sh              # ANDROID_SERIAL, NDK 29, IDROID_TARGET=app, PATH
scripts/poco-x5/check-toolchain.sh    # qué falta en esta máquina
scripts/poco-x5/setup-toolchain.sh    # instala lo que no necesita root
scripts/poco-x5/collect-logs.sh       # logs del teléfono → work/poco-x5/
python3 -I scripts/poco-x5/gpu_floor.py   # qué driver de GPU se usa y qué les falta a los otros
python3 -I scripts/poco-x5/test_gpu_floor.py
scripts/poco-x5/new-branch.sh perf 003 frame-threads-a78   # rama de trabajo desde dev
scripts/poco-x5/sync-upstream.sh --push   # PR con lo nuevo de tiann/iDroid
scripts/poco-x5/github-setup.sh       # (re)aplicar la configuración de GitHub
```

## Documentos
| Archivo | Para qué |
| --- | --- |
| [RAMAS.md](RAMAS.md) | Ramas, PRs, CI y todos los comandos de git/gh |
| [METODOLOGIA.md](METODOLOGIA.md) | Cómo trabajamos: SDD + TDD + medición, ciclo, definición de hecho, ramas |
| [device.md](device.md) | Datos medidos del teléfono y qué implican |
| [specs/](specs/) | Una spec por cambio (`000-plantilla.md` para empezar una) |
| [decisions/](decisions/) | Decisiones (ADR): metodología, ramas, firma del APK |
| [baseline/](baseline/) | Resultados medidos (resúmenes; los logs crudos van a `work/`) |

## Hoja de ruta
1. ✅ Diagnóstico con el APK oficial (spec 001).
2. Compilar desde fuente y reproducir (`ikernel` ya compila; falta `gpu-host` y el APK con GPU).
3. ✅ GPU en la Adreno 619 (spec 002, resuelta por upstream).
4. Rendimiento: medir línea base de FPS; hilos en los A78 (spec 003), 60/120 Hz, memoria, temperatura.
5. Mantenimiento: `sync-upstream.sh` cada semana; proponer a upstream lo que sea general.

## Limitaciones conocidas
- Las piezas que corren dentro de iOS (`guest/*`, bundle Metal) se compilan solo con macOS +
  Xcode. En Linux se reutilizan las del APK oficial o del CI.
- Falta `patch` en el sistema: `sudo dnf install patch` (lo pide `scripts/gpu-sources.sh`).
- Firma del APK propio: [decisions/0003](decisions/0003-firma-y-paquete.md).
