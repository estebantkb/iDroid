# 005 — Turnip en la Adreno 619: UBWC, RenderBox en GPU y modo rendimiento de HyperOS

- **Estado:** en curso (A, B, C y SYSMEM medidos; D medido; faltan E y la revisión visual de B)
- **Rama:** perf/005-turnip-ubwc-renderbox (solo si hay que cambiar valores por defecto)
- **Área:** gpu / rendimiento
- **¿Candidata a upstream?** Sí, si la medida justifica otro valor por defecto para a6xx gen1.

## Problema
Con Turnip, la app usa por defecto el modo `SAFE` = `TU_DEBUG=noubwc` (sin la compresión UBWC de
Adreno, que ahorra ancho de banda de memoria) y deja RenderBox (dibujo de SwiftUI) en la CPU
(`RB_DISABLE_GPU=1`). Ambas decisiones vienen de fallos en la Adreno 830
(`app/src/dev/idroid/panel/Gpu.java`, `supportsRenderBoxGpu`, `TurnipMode`); nadie las ha medido en
una Adreno 619, cuya memoria (LPDDR4X) es justo el cuello de botella típico.

## Evidencia
- `Gpu.java`: `SAFE("TU_DEBUG=noubwc")`, `UBWC_HINT`, `UBWC`, `SYSMEM`; preferencia guardada
  `turnip_mode`, editable en Ajustes de la app.
- `supportsRenderBoxGpu()`: solo con el driver del sistema; con Turnip, RenderBox por CPU.
  Se puede forzar con `files/ikernel.args` (`gpu/README.md`, línea ~829).

## Hipótesis (sin comprobar)
UBWC reduce el tráfico de memoria y sube los FPS al desplazarse; RenderBox en GPU descarga
los A78. Riesgo: artefactos visuales como los de la Adreno 830.

## Alternativas (se miden todas, sin tocar código)
| Variante | Cómo |
| --- | --- |
| A. Por defecto | `SAFE`, `RB_DISABLE_GPU=1` |
| B. UBWC | Ajustes → Turnip → UBWC |
| C. UBWC hint | Ajustes → Turnip → UBWC hint |
| D. B + RenderBox en GPU | además `--guest-env RB_DISABLE_GPU=0` en `files/ikernel.args` |
| E. Mejor de las anteriores + Game Turbo | HyperOS: Seguridad → Game Turbo → añadir iDroid |

## Criterio de aceptación
- Por variante: FPS medio y p99 del tiempo de fotograma con `gpu/perf/drag.sh` en el Home y en
  Ajustes, temperatura al final, y una revisión visual (capturas) de Home, Ajustes, Fotos y Safari.
- Se recomienda la variante con mejor p99 **sin artefactos**. Si una variante distinta de A gana
  ≥ 10 % y no tiene artefactos, se abre un cambio para hacerla la opción por defecto en a6xx gen1
  (y se propone a upstream con los datos).

## Plan de pruebas
1. Línea base A (y spec 003, que usa la misma medición).
2. B, C, D, E con el mismo escenario, teléfono frío, enchufado, brillo fijo.
3. Resultados en `baseline/2026-MM-DD-turnip-modes.md`.

## Resultado
Parcial, 2026-12-21 (`baseline/2026-12-21-turnip-modes.md`), arrastres del Home a 120 Hz:
- A. SAFE: 23,7–25,7 FPS, mediana 41,7 ms.
- **B. UBWC: 27,1–27,6 FPS, mediana 33,6 ms (+12 % FPS)**: supera el umbral del 10 %. Falta la
  revisión visual (Home, Ajustes, Fotos, Safari) antes de proponerlo por defecto.
- C. UBWC hint: igual que B.
- D. UBWC + RenderBox en GPU: sin mejora (mediana igual, p95 peor); RenderBox sigue en la CPU.
- SYSMEM: ~10 FPS, descartado.
- La GPU va al 95–97 % al arrastrar (solo backboardd): el límite es la GPU.
- `gpu/perf/drag.sh` necesita root; se usó `gpu/perf/app-drag.sh`, que da p95, no p99.
