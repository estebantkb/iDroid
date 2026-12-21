# iDroid para el Poco X5 5G

Adaptación y optimización de [iDroid](https://github.com/tiann/iDroid) para el Poco X5 5G
(Snapdragon 695, Adreno 619). Fork: `github.com/estebantkb/iDroid`, rama `poco-x5`.

## Estado (2026-12-21)
- ✅ Fork, ramas, estructura, scripts y skill de desarrollo listos.
- ✅ CPU, kernel, memoria y almacenamiento cumplen los requisitos ([device.md](device.md)).
- ✅ Compilación desde fuente en Linux comprobada (`ikernel` con NDK 29).
- ❌ GPU: los tres drivers son rechazados; iOS dibuja por CPU. Turnip está a **una**
  característica (`storageBuffer16BitAccess`) → [spec 002](specs/002-adreno-619-storage16.md).
- ⏳ Repetir el diagnóstico con la v0.11.0 ([spec 001](specs/001-diagnostico-inicial.md), "Pendiente").

## Empezar a trabajar
```sh
. scripts/poco-x5/env.sh              # ANDROID_SERIAL, NDK 29, IDROID_TARGET=app, PATH
scripts/poco-x5/check-toolchain.sh    # qué falta en esta máquina
scripts/poco-x5/setup-toolchain.sh    # instala lo que no necesita root
scripts/poco-x5/collect-logs.sh       # logs del teléfono → work/poco-x5/
python3 -I scripts/poco-x5/gpu_floor.py   # qué le falta a cada driver de GPU
python3 -I scripts/poco-x5/test_gpu_floor.py
scripts/poco-x5/sync-upstream.sh      # traer cambios de tiann/iDroid
```

## Documentos
| Archivo | Para qué |
| --- | --- |
| [METODOLOGIA.md](METODOLOGIA.md) | Cómo trabajamos: SDD + TDD + medición, ciclo, definición de hecho, ramas |
| [device.md](device.md) | Datos medidos del teléfono y qué implican |
| [specs/](specs/) | Una spec por cambio (`000-plantilla.md` para empezar una) |
| [decisions/](decisions/) | Decisiones (ADR): metodología, ramas, firma del APK |
| [baseline/](baseline/) | Resultados medidos (resúmenes; los logs crudos van a `work/`) |

## Hoja de ruta
1. Diagnóstico con el APK oficial (hecho con datos del 2026-12-17; repetir con v0.11.0).
2. Compilar desde fuente y reproducir (`ikernel` ya compila; falta el APK completo con GPU).
3. GPU en la Adreno 619 (spec 002).
4. Rendimiento: hilos en los A78, tasa de refresco, memoria, temperatura.
5. Mantenimiento: fusionar upstream cada semana; proponer a upstream lo que sea general.

## Limitaciones conocidas
- Las piezas que corren dentro de iOS (`guest/*`, bundle Metal) se compilan solo con macOS +
  Xcode. En Linux se reutilizan las del APK oficial o del CI.
- Falta `patch` en el sistema: `sudo dnf install patch` (lo pide `scripts/gpu-sources.sh`).
- Firma del APK propio: [decisions/0003](decisions/0003-firma-y-paquete.md).
