# 002 — GPU en la Adreno 619: Turnip sin `storageBuffer16BitAccess`

- **Estado:** hecha por upstream (no hizo falta código nuestro)
- **Rama:** ninguna
- **Área:** gpu
- **¿Candidata a upstream?** Sí. El arreglo serviría a toda Adreno 6xx gen1 (615/616/618/619:
  Snapdragon 695, 750G, 732G, 720G…) y a cualquier driver sin 16-bit storage.

## Problema
iDroid dibuja iOS por CPU en el Poco X5 5G porque metal2vulkan rechaza los tres drivers. Turnip
es el que más cerca está: solo le falta `VkPhysicalDeviceVulkan11Features.storageBuffer16BitAccess`
(spec [001](001-diagnostico-inicial.md)).

## Evidencia
- `gpu-probe.log` (2026-12-17): `Turnip Adreno (TM) 619: the device is below the runtime's floor:
  it lacks VkPhysicalDeviceVulkan11Features.storageBuffer16BitAccess`.
- Mesa fijado por el proyecto (`gpu/sources.lock`, commit `fe24cbae`):
  - `src/freedreno/vulkan/tu_device.cc`: `storageBuffer16BitAccess = info->props.storage_16bit`.
  - `src/freedreno/common/freedreno_dev_info.h`: `storage_16bit` = "Whether a 16-bit descriptor can be used".
  - `src/freedreno/common/freedreno_devices.py`: la 619 está en `a6xx_gen1`; `storage_16bit = True`
    aparece a partir de `a6xx_gen3`. Mesa lo trata como un límite del hardware (descriptores de 16 bits).
- El driver de Qualcomm de este teléfono tampoco lo ofrece (está entre sus 24 carencias).

## Hipótesis
Los shaders traducidos de Metal leen o escriben `half`/`short`/`ushort` en buffers de memoria
(`device`/`constant`). Si esos accesos de 16 bits se convierten en accesos de 32 bits (leer la
palabra de 32 bits que lo contiene y extraer o insertar la mitad), el resultado es el mismo
sin necesitar descriptores de 16 bits. *Sin comprobar*: cuántos shaders de iOS lo usan y
cuánto cuesta en rendimiento.

## Alternativas
- **A. metal2vulkan: hacer opcional `storageBuffer16BitAccess`.** Cuando el dispositivo no lo
  tiene, el traductor emite accesos de 32 bits + desplazamientos/máscaras en lugar de tipos de
  16 bits en buffers. Encaja con lo que ya hace el proyecto con `logicOp`, `dualSrcBlend` o
  `nullDescriptor` ("the floor's optional features" en `gpu/patches/metal2vulkan/`).
  Ventaja: sirve para cualquier driver. Riesgo: escrituras de 16 bits concurrentes en la misma
  palabra necesitan atómicos (compare-and-swap) para no pisarse.
- **B. Mesa/Turnip: anunciar `storage_16bit` en gen1.** Descartada salvo nueva evidencia: Mesa
  lo limita por hardware y anunciarlo sin soporte daría resultados corruptos.
- **C. Mesa/Turnip: emular 16-bit storage en el compilador** (bajar los accesos de 16 bits a
  32 bits en NIR para gen1 y entonces anunciar la característica). Sirve a todas las apps
  Vulkan, pero es un cambio a Mesa que hay que mantener en `gpu/patches/mesa/` y que upstream de
  Mesa tendría que aceptar.

Decisión inicial: investigar primero **A** (es donde el proyecto ya resuelve estas carencias) y
dejar **C** como plan B. Registrar la decisión final en `decisions/`.

## Criterio de aceptación
1. `python3 -I scripts/poco-x5/gpu_floor.py` sobre un `gpu-probe.log` nuevo no lista Turnip.
2. `gpu-host.log` no muestra `rt-refused-no-device` y el Home de iOS se dibuja por GPU.
3. Los tests de GPU del proyecto en el teléfono (`gpu/tests/`, `scripts/test-gpu.sh`) no
   empeoran respecto a su estado con dibujo por CPU.
4. Ningún cambio de comportamiento en dispositivos que sí tienen 16-bit storage (la ruta nueva
  solo se activa si falta la característica).

## Plan de pruebas
- Test unitario en metal2vulkan (o en `gpu/tests/`) con un shader que lee y escribe `half` y
  `ushort` en un buffer, ejecutado con la característica desactivada: debe dar los mismos
  valores que con ella. Debe fallar (rechazo del dispositivo) antes del cambio.
- Teléfono: compilar APK con GPU (`scripts/gpu-sources.sh`, `scripts/build-gpu.sh`,
  `scripts/build-apk.sh`), instalar, arrancar, `collect-logs.sh 002` y `gpu_floor.py`.

## Requisitos previos
- `sudo dnf install patch` (lo necesita `scripts/gpu-sources.sh`).
- Para Turnip: Meson, mako, LLVM/clang, libclc, glslang, spirv-tools (ver el paso "Turnip,
  PanVK and libadrenotools" de `.github/workflows/apk.yml`).
- Decisión 0003 (firma y paquete) resuelta antes de instalar un APK propio.

## Resultado (2026-12-21)
Upstream resolvió esto con la alternativa **A** antes de que empezáramos:
`c713573b gpu: make 16-bit storage optional for Adreno 6xx (#3061)`
(`gpu/patches/metal2vulkan/16-bit-storage-buffer-access-leaves-the-floor-Adreno.patch`).
Con la v0.11.0 instalada, `gpu-host.log` muestra el driver del sistema rechazado y Turnip aceptado
(`gpu-host: listening on`), y logcat dice `the GPU's host is up (Turnip, YES)`.
`gpu_floor.py` da `Taken: Turnip (libvulkan_freedreno.so)`. iOS dibuja por GPU.
Lección: antes de abrir una spec, `sync-upstream.sh` y buscar en `git log -S` si ya está hecho.
