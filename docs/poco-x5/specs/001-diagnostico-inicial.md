# 001 — Diagnóstico inicial del Poco X5 5G

- **Estado:** hecha
- **Rama:** poco-x5
- **Área:** todas
- **¿Candidata a upstream?** No; sus datos pueden ir a un issue de compatibilidad.

## Problema
Saber qué le impide a iDroid funcionar bien en este teléfono antes de tocar código.

## Evidencia
Datos del teléfono (`scripts/poco-x5/device-info.sh`, 2026-12-21): ver [../device.md](../device.md).

Requisitos de `KNOWN-ISSUES.md`:

| Requisito | Poco X5 5G | Resultado |
| --- | --- | --- |
| LSE atomics | `atomics` presente | cumple |
| Kernel (sin PAuth: Linux ≥ 4.19) | 5.4.289, sin `paca`/`pacg` | cumple |
| RCpc | `lrcpc` presente | cumple |
| Memoria (6 GB, 8 recomendados) | ~7.3 GB útiles | cumple |
| Almacenamiento (50 GB libres) | 167 GB | cumple |
| GPU por encima del mínimo de metal2vulkan | ver abajo | **no cumple** |

Logs de la app del 2026-12-17 (iDroid instalado entonces; iOS llegó a arrancar):
`gpu-host` prueba tres drivers y los tres son rechazados (`rt-refused-no-device`), así que
iOS dibuja por CPU:

| Driver | Lo que le falta | Resumen |
| --- | --- | --- |
| Qualcomm (Vulkan 1.1.128) | Vulkan 1.3 | descartado |
| Adaptador 1.3 sobre Qualcomm | 24 cosas: `shaderInt64`, descriptor indexing, `timelineSemaphore`, límites update-after-bind… | descartado |
| **Turnip (Mesa) en la Adreno 619** | **solo `VkPhysicalDeviceVulkan11Features.storageBuffer16BitAccess`** | **a 1 característica** |

Resumen en [../baseline/2026-12-17-gpu-floor.md](../baseline/2026-12-17-gpu-floor.md).

## Conclusión
La CPU, el kernel y la memoria cumplen. El bloqueo es la GPU, y el camino más corto es
Turnip, al que le falta una sola característica. Sigue en
[002-adreno-619-storage16.md](002-adreno-619-storage16.md).

## Repetición con la v0.11.0 (2026-12-21)
- Turnip aceptado: iOS dibuja por GPU (ver spec 002, resultado).
- Nuevo hallazgo: `gpu-host: the CPU placement: none (the P set is 2 of 8 CPUs: fewer than four)`
  → spec [003](003-hilos-de-frame-en-los-a78.md).
- La pantalla de la app va a `live refresh 60.0 Hz`, aunque el panel admite 120 Hz.
- Modo de pantalla de iOS: `1170x2598@3`.
- Pendiente para la línea base de rendimiento: FPS y tiempos de fotograma (spec 003).
