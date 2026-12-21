# NNN — Título corto

- **Estado:** propuesta | en curso | hecha | descartada
- **Rama:** feat/NNN-tema
- **Área:** kernel | gpu | app | fwprep | rendimiento
- **¿Candidata a upstream?** sí / no, por qué

## Problema
Qué pasa hoy en el Poco X5 5G, en una o dos frases.

## Evidencia
Líneas de log, números o capturas (resumidas; los logs crudos quedan en `work/poco-x5/`).

## Hipótesis
Qué creemos que lo causa y qué lo arreglaría. Lo que no está comprobado se marca como tal.

## Alternativas
Las opciones consideradas y por qué se elige una (si la decisión pesa, va también a `decisions/`).

## Criterio de aceptación
Condiciones verificables: "`gpu_floor.py` no informa de ningún driver rechazado",
"FPS medio del Home ≥ 55 en `gpu/perf/...`", etc.

## Plan de pruebas
- Test automático (archivo y comando) que falla antes del cambio.
- Prueba en el teléfono: comandos y qué mirar.

## Resultado
Rellenar al terminar: qué se cambió (commits), números de antes y después.
