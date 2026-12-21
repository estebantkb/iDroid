# Qué hacen otras adaptaciones de iDroid, y qué tomamos

Revisión del 2026-12-21. tiann/iDroid tiene 2.027 forks; casi todos son copias sin cambios.
Se revisaron los que tienen cambios propios y los que apuntan a hardware parecido al Poco X5 5G
(ARMv8.2 sin PAuth, Adreno 6xx, HyperOS). Los números "por delante / por detrás" son commits
frente a `tiann/iDroid` `main` ese día.

## Lo que falta en nuestra CPU (medido en el teléfono)
`jscvt` **no**, `sha3` **no**, `paca`/`pacg` **no** (sin PAuth), `lrcpc` sí, `ilrcpc` no.
Upstream ya resuelve PAC y LDAPR reescribiendo el código la primera vez que falla
(`kernel/plain_forms.h`, `fwprep`), pero **`FJCVTZS` y SHA3 se emulan con una señal SIGILL en
cada ejecución** (`kernel/isa_compat.cpp`). `FJCVTZS` es la conversión de números de JavaScript
que usa JavaScriptCore (Safari, apps web): es el punto más prometedor → spec 004.

## Repositorios revisados

| Repositorio | Hardware / objetivo | Qué hace | Para nosotros |
| --- | --- | --- | --- |
| [open-accel/KryoX](https://github.com/open-accel/KryoX) | Galaxy A71: SD730, **ARMv8.2, Adreno 618** (misma familia a6xx gen1), Linux 4.14 | "Patches A–E": cargas del invitado sin `process_vm_readv`, SipHash de PACGA precalculado, **parcheo en el primer fallo de `FJCVTZS` y SHA3**, más rutas rápidas de `svc`, Turnip por SoC; plantilla de issue "driver request"; paquete propio `org.openaccel.kryox` | **Muy relevante.** La idea C (spec 004) y la D (rutas rápidas) aplican a nuestra CPU. Pero llegaron en un solo commit enorme, sin tests nuevos visibles y probados en un solo teléfono: tomamos las ideas y las reimplementamos con test y medición, con su atribución si se porta código (GPL-3.0, compatible). |
| [520Yui940/iDroid](https://github.com/520Yui940/iDroid) | Dimensity 9500 | Paquete paralelo `dev.idroid.mt6993` con puerto de panel aislado; 90 Hz por defecto; escalado 2x | Confirma la opción 2 de la decisión 0003 (paquete propio). 90 Hz por defecto: a medir en el Poco (spec 007). Malo: 898 commits por detrás de upstream y commits que "injertan WP-1..WP-8" de golpe. |
| [hmascs/iDroid-plus](https://github.com/hmascs/iDroid-plus) | "Móviles chinos" | Renombra el paquete a `com.antutu.ABenchMark` para que el sistema le dé el perfil de rendimiento de un benchmark; además investiga Apple ID, FairPlay y Anisette | **No se adopta.** Hacerse pasar por la app de otra empresa engaña al sistema y a la tienda; y FairPlay/Anisette va contra `AGENTS.md` (nada de saltarse protecciones). Alternativa honesta en HyperOS: añadir iDroid a mano a **Game Turbo** / modo rendimiento (spec 005, parte de usuario). |
| [iamr0s/iDroid](https://github.com/iamr0s/iDroid) | General | Caché de pipelines que sobrevive a reinicios, sensores y Wi-Fi sin root, CarPlay; CI con `VERSION_NAME` de reserva cuando el fork no tiene tags | La caché ya está en upstream (#3644). Tomamos el truco del CI cuando compilemos el APK en GitHub (los forks no traen los tags). |
| [CodeByArnob/iDroid](https://github.com/CodeByArnob/iDroid) | Multidispositivo | "Phase Zero audit", `CHANGELOG`, paquete propio, límites en respuestas MIG | Adoptamos el `CHANGELOG` bilingüe y la auditoría inicial (ya la tenemos: spec 001). |
| [FengQiuFQ/MapleDroid-Next](https://github.com/FengQiuFQ/MapleDroid-Next) | General | 1.475 commits de cámara/GPU con tests en Actions; **lo subió todo a upstream** y cerró el fork | La práctica más sana: upstream primero. Un fork que no devuelve sus arreglos se queda atrás (ver 520Yui940). |
| [duykhang020806/iHyper](https://github.com/duykhang020806/iHyper) | HyperOS | Solo cambia el README | Nada que tomar. |
| `ppranee061-cpu/iDroid-POCO-Optimized`, `SanPiw/iDroid-zircon-fixes` | Poco, Redmi | Vacíos (6 KB y 0 KB) | Nada. |
| `0xkabeno2/iDroid-Lite` | ARMv8.2 A76/A77/A78 + A55, Linux 5.4/5.10 | Ya no existe (404) | Su descripción coincide con nuestro caso; upstream absorbió esa línea de trabajo (rama `pixel6-isa`). |

## Lo que encontramos en el propio upstream al revisar
- La app ya recuerda el driver que funcionó y lo prueba primero (`Gpu.java`, `preferTurnip`):
  añadir `SM6375` a una lista, como el Patch E de KryoX, no aportaría nada duradero.
- Con Turnip, el modo por defecto es `SAFE` = `TU_DEBUG=noubwc` (**sin compresión UBWC**) y
  RenderBox va por CPU (`RB_DISABLE_GPU=1`), por fallos vistos en la Adreno 830, no en la 619.
  Se puede cambiar en Ajustes → Turnip y en `files/ikernel.args` → spec 005: medir.

## Buenas prácticas que adoptamos
1. **Upstream primero** (MapleDroid): lo general se propone a tiann/iDroid; el fork solo
   guarda lo propio del Poco.
2. **Sincronizar a menudo** (contraejemplo: 520Yui940, 898 commits atrás):
   `sync-upstream.sh --push` cada semana.
3. **Commits pequeños, con test y medición** (contraejemplo: KryoX y 520Yui940, varias
   optimizaciones en un commit): una spec, un cambio, un número.
4. **Commits y PR bilingües** (inglés y español), como pide el proyecto: ver METODOLOGIA.md.
5. **`CHANGELOG.md` bilingüe** de nuestras versiones (`v0.11.0-poco.N`).
6. **Plantilla de issue con los datos del dispositivo** (KryoX): `scripts/poco-x5/device-info.sh`
   + logs.
7. **Paquete propio cuando toque la app** (KryoX, 520Yui940, CodeByArnob): con nombre propio,
   no el de otra app (decisión 0003).

## Lo que no adoptamos, y por qué
- Hacerse pasar por otra app (`com.antutu.ABenchMark`).
- FairPlay, Anisette, jailbreak: van contra las reglas del proyecto y los términos de Apple.
- Commits enormes sin tests, y forks que dejan de sincronizar.

## Specs que salen de aquí
- [004](specs/004-jscvt-sha3-sin-trampa.md): `FJCVTZS` y SHA3 sin SIGILL en cada ejecución.
- [005](specs/005-turnip-ubwc-renderbox.md): modo de Turnip (UBWC) y RenderBox en GPU en la Adreno 619.
- 006 (pendiente): paquete propio `dev.idroid.panel.poco` (decisión 0003, opción 2).
- 007 (pendiente): 60 / 90 / 120 Hz en el Poco, medido.
