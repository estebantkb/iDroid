# 003 — Hilos de cada fotograma en los dos Cortex-A78

- **Estado:** propuesta
- **Rama:** perf/003-frame-threads-a78
- **Área:** gpu / rendimiento
- **¿Candidata a upstream?** Sí, si las medidas lo justifican: afectaría a todo SoC 2 grandes + 6
  pequeños (Snapdragon 695/778G/7 Gen 1, Dimensity 700/900…).

## Problema
En el Poco X5 5G, `gpu-host` no fija ningún hilo de fotograma a los núcleos rápidos:
`the CPU placement: none (the P set is 2 of 8 CPUs: fewer than four)`. El planificador de
Android puede dejar esos hilos en los A55 (1.8 GHz, mucho más lentos que los A78 a 2.2 GHz).

## Evidencia
- `gpu-host.log` v0.11.0 (baseline/2026-12-21-v0.11-gpu.md).
- Código: `gpu/host/gpu_perf.hpp` (líneas ~199-203): `if (hw_p_set.size() < 4)` → sin fijar.
- Motivo de upstream (`docs/gpu/soc-cpu-placement.md`): los SoC con 2 o 3 núcleos grandes no
  se fijan para no saturarlos (son varios hilos por fotograma: `reims-vgpu.wind`, `m2v-submit`,
  `m2v-complete`, `gpu-service`, `display-link`, `rvg-*`…).

## Hipótesis (sin comprobar)
Fijar a los A78 solo los hilos más calientes (p. ej. `reims-vgpu.wind` y `m2v-submit`), y dejar
el resto libres, baja el tiempo de fotograma sin saturar los dos núcleos. Puede que no: la
GPU (Adreno 619) podría ser el cuello de botella y no la CPU. Por eso se mide primero.

## Alternativas
- A. No hacer nada (comportamiento de upstream).
- B. Fijar todos los hilos de fotograma a los 2 A78 (lo que upstream evita).
- C. Fijar solo los 1-2 hilos más calientes a los A78.
- D. No fijar, pero pedir al planificador preferencia por los grandes (uclamp/`sched_setattr`
  con `util_min`) si el kernel 5.4 del Poco lo permite a una app.

## Criterio de aceptación
Con el mismo escenario (`gpu/perf/drag.sh` o `app-drag.sh` sobre el Home, teléfono frío y
cargando), la opción elegida mejora el tiempo de fotograma p50 o p99 en ≥ 10 % frente a A, sin
subir la temperatura de forma notable. Si ninguna lo consigue, la spec se cierra como
descartada con los números.

## Plan de pruebas
1. Línea base (A): `gpu/perf/cpu.sh` (sistema en reposo) y luego `gpu/perf/drag.sh`; anotar
   FPS y p50/p99 en `baseline/`. Ver uso exacto en `gpu/README.md` (FPS benchmarks).
2. Test unitario en `tests/host/gpuperftest.cpp` para la regla nueva (2 P + 6 E → qué se fija),
   en rojo antes del cambio.
3. Compilar `gpu-host`, probarlo sin reinstalar el APK (`IDROID_TARGET=app`, decisión 0003),
   medir B, C (y D si es posible) con el mismo escenario.

## Notas
- Relacionado: la app muestra a 60 Hz aunque el panel admite 120 Hz. Con esta GPU, 60 Hz
  estables pueden ser mejores; candidato a spec 004 tras medir.

## Resultado
(pendiente)
