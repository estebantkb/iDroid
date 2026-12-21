# 0003 — Firma del APK propio y nombre de paquete

- **Fecha:** 2026-12-21 · **Estado:** abierta (decidir antes de instalar el primer APK propio)

## Contexto
El APK oficial está firmado con la clave privada del proyecto. Un APK compilado aquí lleva
nuestra clave, y Android no deja instalarlo encima del oficial (`dev.idroid.panel`).
El teléfono ya tiene iOS preparado en los datos de la app oficial (`files/root`, `files/disks`).

## Opciones
1. **Desinstalar el oficial e instalar el nuestro** con el mismo paquete. Se pierden los datos
   de iOS (hay que volver a descargar y preparar el firmware: decenas de GB).
2. **Paquete propio** (p. ej. `dev.idroid.panel.poco`) que conviva con el oficial. Hay que
   cambiar el id en `app/AndroidManifest.xml` y revisar dónde el código asume
   `dev.idroid.panel` (`scripts/device.sh` usa `PKG=dev.idroid.panel`, `run-as`, etc.).
   Es también lo que pide `TRADEMARKS.md` si algún día se distribuye.
3. **Sin APK propio al principio:** iterar con `IDROID_TARGET=app` copiando binarios
   (`ikernel`, `gpu-host`) a `files/dev/` del oficial con `run-as` (lo describe `AGENTS.md`).
   Sirve para kernel y GPU sin reinstalar.

## Recomendación
Empezar con la 3 (no toca los datos), y pasar a la 2 cuando haga falta cambiar la app Java.
