# 004 — `FJCVTZS` y SHA3 sin una trampa SIGILL en cada ejecución

- **Estado:** propuesta
- **Rama:** perf/004-jscvt-sha3-first-trap
- **Área:** kernel / rendimiento
- **¿Candidata a upstream?** Sí: toda CPU ARMv8.2 sin `jscvt`/`sha3` (Cortex-A76/A77/A78,
  Snapdragon 695/7xx/8xx antiguos, Pixel 6…).

## Problema
La CPU del Poco no tiene `jscvt` ni `sha3`. `ikernel` emula esas instrucciones en el manejador de
SIGILL (`kernel/isa_compat.cpp`: `jscvt()`, `sha3()`) **cada vez** que se ejecutan; a diferencia
de PAC y LDAPR, no hay reescritura en el primer fallo (`kernel/plain_forms.h` no las cubre porque
no tienen una "forma simple" de una sola instrucción).

## Evidencia
- `/proc/cpuinfo` del Poco: sin `jscvt`, sin `sha3` (INVESTIGACION-FORKS.md).
- Código de upstream (`isa_compat.cpp`, `emulate()`): `jscvt(m, insn)` y `sha3(m, insn)` tras
  `plain_form()`, sin reescritura.
- KryoX (Adreno 618, ARMv8.2) lo resolvió con "first-fault inline stubs" (su Patch C); sin
  medidas publicadas.
- **Falta:** cuántas trampas por segundo hay en el Poco con Safari o una web pesada. Sin ese
  número no se empieza a programar el arreglo.

## Hipótesis (sin comprobar)
JavaScriptCore ejecuta `FJCVTZS` en cada conversión de número a entero de JavaScript; cada
trampa cuesta microsegundos (señal + vuelta), así que una web pesada puede perder una parte
grande de su tiempo de CPU aquí.

## Alternativas
- A. Nada (upstream).
- B. **Reescritura en el primer fallo hacia un stub**: sustituir la instrucción por un `B` a un
  stub en una página propia que haga la conversión con instrucciones que sí existen y vuelva.
  Es lo que upstream ya hace con `pacga` (`docs/pacga.md`, `loader::patch_pacga`): mismo
  mecanismo, mismas garantías (dentro del shared cache y de imágenes conocidas).
- C. Reescribir en `fwprep` (antes del arranque) los sitios del shared cache, como
  `rewriteCode` para PAC. Cubre el shared cache pero no el JIT.
- Nota: el código generado por el JIT de JavaScriptCore en tiempo de ejecución no está en el
  shared cache; hay que comprobar si el JIT emite `FJCVTZS` cuando la CPU no lo anuncia
  (`hw.optional.arm.FEAT_JSCVT` = 0 en `bsd_sysctl.cpp`). Si respeta ese 0, solo importa el
  código precompilado.

## Criterio de aceptación
1. Medida: contador de trampas `jscvt`/`sha3` por proceso, visible en el log (`--log` existente
   o uno nuevo), con número antes del cambio en un escenario fijo (Safari cargando una web de
   referencia guardada, o un benchmark JS sin red).
2. Después del cambio: trampas por segundo ↓ ≥ 90 % en el mismo escenario, y el tiempo del
   benchmark JS mejora de forma medible (≥ 5 %), o la spec se cierra con los números.
3. Resultados idénticos: test con los casos límite de `FJCVTZS` (NaN, ±Inf, ±0, fuera de rango,
   flag Z) y de EOR3/BCAX/RAX1/XAR, comparando stub contra la emulación actual.

## Plan de pruebas
1. Test en `tests/host/` del stub frente a `isa_compat::jscvt` con una tabla de valores (rojo:
   el stub no existe).
2. Contador de trampas (paso de medición, commit propio).
3. Medir en el Poco con `IDROID_TARGET=app` sin reinstalar el APK (decisión 0003).

## Resultado
(pendiente)
