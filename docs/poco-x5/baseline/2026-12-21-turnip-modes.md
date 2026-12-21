# Modos de Turnip y resolución en la Adreno 619 — 2026-12-21

iDroid 0.11.0-149-gd10d0d8f (beta), Poco X5 5G, pantalla a 120 Hz (`peak_refresh_rate=120`;
ikernel arranca con `--refresh 120`), enchufado, batería 29–31 °C. Spec 005.

## Cómo se midió
`scripts/poco-x5/bench-gpu.sh LABEL [opciones de gpu-host]` por variante: reinicio limpio de iOS,
2,5 min de reposo, CPU en reposo (`gpu/perf/cpu.sh 15`), dos tandas de `gpu/perf/app-drag.sh home`
(12 arrastres de página del Home cada una) y la siguiente línea de un minuto de reims-vgpu. El modo
de Turnip se cambia con `files/gpu-host.args` (`--env TU_DEBUG=...`, que va después de las
opciones de la app y gana: comprobado en `/proc/PID/cmdline` de `libgpuhost.so`).
Cada medición guarda una captura al empezar y otra al acabar los arrastres; `same_screen.py`
marca la medición como no válida si iOS terminó en otra página.

## Resultado: modos de Turnip (1170×2598@3, el tamaño por defecto)
| Variante | `TU_DEBUG` | FPS entregados (2 tandas) | Mediana / p95 entre frames | GPU en el minuto siguiente |
| --- | --- | --- | --- | --- |
| A. SAFE (por defecto) | `noubwc` | 23,7 · 25,7 | 41,7 / 67–75 ms | 12,6 s |
| **B. UBWC** | (vacío) | **27,6 · 27,1** | **33,6** / 67–75 ms | 12,3 s |
| C. UBWC + hint | vacío + `FD_DEV_FEATURES=enable_tp_ubwc_flag_hint=1` | 27,6 · 26,9 | 33,4 / 67–75 ms | 11,6 s |
| SYSMEM | `sysmem,noubwc` | 9,8 · 10,0 | 84–101 / 192–259 ms | 10,7 s |

- **UBWC: +12 % de FPS y −19 % de mediana** frente a SAFE. El hint no añade nada medible.
- Repetición de UBWC (otro arranque, 01:43): 27,6 · 27,4 FPS, mediana 33,5 ms, válida. Estable.
- **D. UBWC + RenderBox en la GPU** (`--system-env RB_DISABLE_GPU=0` en `ikernel.args`, comprobado
  en la línea de comandos de ikernel): 20,1 · 28,2 FPS, mediana 33,5 ms, p95 108 ms en la primera
  tanda. Sin mejora sobre UBWC y con riesgo de artefactos: RenderBox se queda en la CPU.
- **SYSMEM es 2,7× más lento**: 1.680 reinicios de pase por minuto (frente a ~300). Descartado.
- Las capturas de las cuatro variantes muestran la primera página del Home.

## Diagnóstico (SAFE con `gpu-host -v` e ikernel `--log frames`)
- Solo `backboardd` (el compositor de iOS) usa la GPU: **950–973 ms de GPU por segundo** al
  arrastrar, o sea, la GPU va al 95–97 %. Cada frame del compositor: **33,8 ms de GPU, 5,2 pases**.
- `the CPU placement: none (the P set is 2 of 8 CPUs: fewer than four)`: no se fijan hilos en los
  A78, pero el límite es la GPU, no la CPU. La spec 003 queda en pausa con este dato.
- CPU en reposo: ~55–59 % de una CPU (SpringBoard 12–31 %, backboardd 11–12 %).

## Resolución (`--phone-display` en `files/ikernel.args`): sin conclusión
| Variante | Píxeles | Lo que pasó |
| --- | --- | --- |
| 390 pt @3 = 1170×2598 (por defecto) | 3,04 M | normal |
| 360 pt @3 = 1080×2400 (exacta a la pantalla) | 2,59 M | falta la hora en la barra de estado; 5.900–13.800 pases/min en reposo (frente a ~2.200); los arrastres fallan y acaban en la vista de widgets (**no válido**) |
| 360 pt @2 = 720×1600 | 1,15 M | empezó en la vista de widgets (**no válido**) |

Hipótesis descartada: borrar la caché de MobileGestalt antes de arrancar a 1080×2400 (la app solo
la borra cuando cambia la escala) no devuelve la hora, y los arrastres siguen fallando
(13,8 · 14,8 FPS, no válido).

Con menos píxeles debería ir más rápido, pero en este build los anchos distintos de 390 pt
cambian el comportamiento de iOS. Hay que investigarlo aparte antes de usar esta palanca.

## Errores de medición corregidos
- Las primeras mediciones (~10,5 FPS, "100 ms por frame") arrastraron **dentro de la app Ajustes de
  iOS**: era el ritmo de reposo (el icono del Reloj redibuja cada ~100 ms), no un desplazamiento.
  Por eso `bench-gpu.sh` guarda ahora capturas y comprueba la página.

Datos crudos: `work/poco-x5/bench/2026-12-21T*` (no se suben).
