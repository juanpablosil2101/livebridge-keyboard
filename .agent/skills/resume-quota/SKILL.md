---
name: resume-quota
description: Reanuda automáticamente el desarrollo y QA de LiveBridge Keyboard tras pausa de cuota o al pasar a macOS, leyendo exclusivamente AGENTS.md y PROGRESS.md.
---

Sigue exactamente las instrucciones definidas en `.agent/workflows/resume-quota.md`:
1. Lee únicamente `AGENTS.md` y `PROGRESS.md` sin escanear archivos completados.
2. Verifica `uname -a`, `git status -sb` y disponibilidad de `xcodegen` / `xcodebuild`.
3. Ejecuta el **Próximo Paso Atómico** registrado en `PROGRESS.md`, respetando `.agent/rules/ios-architecture.md` (redirección de logs a `/tmp/build.log`, memoria < 35 MB, cero API keys).
4. Actualiza `PROGRESS.md` (máx. 80 líneas) y crea un `git commit` limpio tras cada hito verificado.
