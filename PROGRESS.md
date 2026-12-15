# PROGRESS.md — Bitácora de Continuidad (LiveBridge Keyboard)

## Estado Global
- **Fase Actual:** Fase 2 (Diccionario SQLite FTS5 y Motor `LiveBridgeCore`)
- **Última Fase Completada:** Fase 1 — Planificación, Spike y Skeleton XcodeGen `[DONE]`
- **Modelo Activo Recomendado:** `Gemini Pro` (Agente 2 — iOS Core & Offline NLP)

## Auditoría de Entorno
- **Host Actual:** Windows 11 (`Win32NT 10.0.26300.0`) — `git 2.53.0`, `Python 3.12.10`, `SQLite 3.49.1 (FTS5 OK)`.
- **macOS/Xcode:** Compilación física `xcodegen` + `xcodebuild` + `simctl` preparada para ejecución directa en Mac vía `Scripts/mac_qa_pipeline.sh`.

## Hitos por Fase
- [x] **Fase 0:** Reglas `.agent/rules/ios-architecture.md`, `.agent/workflows/resume-quota.md`, `AGENTS.md`, `.gitattributes` (LF) y `task.md`.
- [x] **Fase 1:** `implementation_plan.md`, `ARCHITECTURE.md`, `Docs/SPIKE_TRANSLATION_EXTENSION.md`, `project.yml`, `Config/*.plist` y skeleton Swift de 5 targets.
- [ ] **Fase 2:** `Scripts/build_lexicon.py` -> `Resources/LiveBridgeLexicon.sqlite` (< 8 MB, 6,500+ entradas FTS5) + `LiveBridgeCore` completo + `LiveBridgeCoreTests`.
- [ ] **Fase 3:** `LiveBridgeKeyboard` (`UIInputViewController` QWERTY ES + barra Top/Bottom + inspector + TTS) y `LiveBridgeApp` (SwiftUI onboarding + idiomas + ajustes + sandbox).
- [ ] **Fase 4:** `LiveBridgeUITests`, `Scripts/mac_qa_pipeline.sh`, auditoría Python/SQLite/Swift y `QA_REPORT.md` + `walkthrough.md`.
- [ ] **Fase 5:** Checklist de 6 pasos USB + `xcrun devicectl` para iPhone 14 físico.

## Próximo Paso Atómico
Ejecutar `Scripts/build_lexicon.py` para generar `Resources/LiveBridgeLexicon.sqlite` (< 8 MB) e implementar todos los motores de `Sources/LiveBridgeCore/` junto con `Tests/LiveBridgeCoreTests/`.
