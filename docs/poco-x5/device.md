# El teléfono: Poco X5 5G

Generado con `scripts/poco-x5/device-info.sh` (regenerar tras cada actualización del sistema).

- SoC: SM6375
- Android 14 (SDK 34), OS1.0 V816.0.25.0.UMPMIXM
- Kernel: 5.4.289-qgki-g4e27a72000be
- CPU features:  fp asimd evtstrm aes pmull sha1 sha2 crc32 atomics fphp asimdhp cpuid asimdrdm lrcpc dcpop asimddp
- CPU clusters (cpufreq policies):
  - policy0: cpus 0 1 2 3 4 5, max 1804 MHz
  - policy6: cpus 6 7, max 2208 MHz
- Memory: 7.3 GB
- Free on /data: 167G
- GPU: Qualcomm, Adreno (TM) 619, OpenGL ES 3.2 V@0530.0 (GIT@c263890aed, Ifb496a9c37, 1656315076) (Date:06/27/22)
- Display: 1080x2400, modes 60/90/120 Hz
- iDroid: versionName=0.11.0

## Lo que significa para iDroid
- **CPU (Snapdragon 695):** 6× Cortex-A55 a 1.8 GHz (policy0) + 2× Cortex-A78 a 2.2 GHz
  (policy6). ARMv8.2 con LSE y RCpc, **sin PAuth**: usa el camino sin PAuth de upstream (rama
  `pixel6-isa`, ya en `main`). Los hilos de cada fotograma deberían ir a los A78
  (`docs/gpu/soc-cpu-placement.md`, `gpu/host/gpu_perf.hpp`).
- **Kernel 5.4:** suficiente porque no hay PAuth (sin PAuth basta Linux ≥ 4.19).
- **Memoria ~7.3 GB útiles:** por encima de los 6 GB mínimos, por debajo de los 8 recomendados;
  Android puede matar iOS si falta memoria. Activar "ampliación de memoria" en HyperOS ayuda.
- **GPU Adreno 619 (a6xx gen1):** el bloqueo actual, ver specs 001 y 002. Además es una GPU
  modesta (1 CCU, 512 KB de GMEM): incluso con GPU habrá que medir y ajustar.
- **Pantalla 1080×2400, 60/90/120 Hz:** con esta GPU, 60 Hz puede ser más fluido que 120 Hz
  inestable; se decidirá midiendo.
