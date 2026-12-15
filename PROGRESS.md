# PROGRESS.md — Bitácora de Continuidad (LiveBridge Keyboard)

## Estado Global
- **Fase Actual:** Fase 4b — Verificación física en Mac (pipeline listo, no ejecutado)
- **Última Fase Completada:** Fase 4 — QA local (auditoría 103/103 en verde) `[DONE]`
- **Modelo Recomendado:** `Gemini Flash` (Agente 4 — QA & Build Verifier)

## Métricas Verificadas
- Léxico: 6,719 entradas · 3.36 MB · FTS5 < 5 ms · integrity ok.
- `python Scripts/audit_project.py` → 103/103 (reglas de extensión, privacidad, project.yml, plists, scripts LF).
- Sin evidencia todavía de `xcodebuild` / `simctl`: el host actual es Windows.

## Hitos por Fase
- [x] **Fase 0:** Reglas, workflow resume-quota, AGENTS.md, .gitattributes LF.
- [x] **Fase 1:** Plan, ARCHITECTURE.md, Spike Translation, project.yml, Info.plists.
- [x] **Fase 2:** build_lexicon.py + SQLite FTS5 + LiveBridgeCore + 5 suites de unit tests.
- [x] **Fase 3:** LiveBridgeKeyboard (6 archivos) + LiveBridgeApp (6 archivos). Corregidos: skeletons duplicados, SWIFT_VERSION, plists sobrescritos por XcodeGen, Core duplicado en tests.
- [x] **Fase 4 (local):** LiveBridgeUITests (7), mac_qa_pipeline.sh, deploy_iphone14.sh, audit_project.py, QA_REPORT.md.
- [ ] **Fase 4b (Mac):** `bash Scripts/mac_qa_pipeline.sh` en verde.
- [ ] **Fase 5:** Despliegue en el iPhone 14 por USB (checklist de 6 pasos en el walkthrough).

## Próximo Paso Atómico
En la Mac: `git clone` del repo → `bash Scripts/mac_qa_pipeline.sh`. Si falla el build, leer solo
la salida filtrada de `/tmp/build.log`, corregir el archivo indicado, volver a correr y hacer commit en verde.
