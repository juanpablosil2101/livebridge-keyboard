---
description: Flujo automatizado de reanudación tras reinicio de cuota o cambio de máquina (Windows <-> Mac)
---

# Workflow: Resume Quota & Cross-Session Continuity (`/resume-quota`)

Ejecuta este procedimiento determinista al retomar el proyecto después de una pausa por cuota de suscripción o al abrir el repositorio en la Mac con Xcode:

## Paso 1 — Lectura Mínima de Contexto (Ahorro Estricto de Tokens)
1. Lee **únicamente** estos dos archivos de estado:
   - `AGENTS.md` (topología de agentes, selector de modelo recomendado y reglas operativas).
   - `PROGRESS.md` (fase actual, último commit verificado y **Próximo Paso Atómico Exacto**).
2. **NO** escanees todo el árbol de archivos ni leas código fuente que ya esté marcado como `[DONE]` en `PROGRESS.md`, salvo que un error de compilación apunte explícitamente a un archivo concreto.

## Paso 2 — Verificación Rápida del Entorno Local (1 comando)
Ejecuta una auditoría ligera de 1 línea:
```bash
uname -a && git status -sb && git log -n 3 --oneline && xcodebuild -version 2>/dev/null
```
- Si estás en **macOS con Xcode**: verifica si `LiveBridge.xcodeproj` existe; si no existe o `project.yml` cambió, ejecuta `xcodegen generate`.
- Verifica el selector de modelo en el **Agent Manager** según la tabla de `AGENTS.md`:
  - Tareas de compilación, tests, `simctl`, memoria y `QA_REPORT.md` -> Cambiar a **Gemini Flash** (Agente 4).
  - Tareas de arquitectura o refactor complejo en Swift/NLP -> Usar **Gemini Pro** (Agentes 1–3).

## Paso 3 — Ejecución Atómica y Persistencia
1. Ejecuta exactamente la tarea indicada en la sección `## Próximo Paso Atómico` de `PROGRESS.md`.
2. Si involucra `xcodebuild`, respeta siempre la redirección silenciosa:
   ```bash
   xcodebuild -project LiveBridge.xcodeproj -scheme LiveBridgeApp -destination 'platform=iOS Simulator,name=iPhone 14' build > /tmp/build.log 2>&1 || grep -E "error:|fatal error:|failed|TEST FAILED" /tmp/build.log | tail -n 40
   ```
3. Al terminar el módulo en verde:
   - Actualiza `PROGRESS.md` (manteniéndolo siempre **≤ 80 líneas**).
   - Realiza un `git commit` atómico descriptivo.
   - Si llegaste a la **Fase 5 (Despliegue Físico al iPhone 14)**, detente y entrega al usuario el checklist de 6 pasos USB + `xcrun devicectl`.
