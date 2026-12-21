# 0001 — Metodología: SDD + TDD + medición

- **Fecha:** 2026-12-21 · **Estado:** aceptada

## Contexto
El proyecto es grande (kernel que imita a XNU, traducción Metal→Vulkan, preparación de
firmware) y la adaptación a un teléfono concreto mezcla decisiones de diseño, arreglos de
lógica y optimización de rendimiento.

## Decisión
Spec antes de cada cambio (SDD), test antes del código cuando hay arnés (TDD) y medición
antes/después para rendimiento. Detalle en [../METODOLOGIA.md](../METODOLOGIA.md).

## Consecuencias
Más documentación por cambio, a cambio de saber siempre por qué se hizo algo y poder
proponerlo a upstream con evidencia.
