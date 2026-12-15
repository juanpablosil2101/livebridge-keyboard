# PROGRESS.md — Bitácora de Continuidad (LiveBridge Keyboard)

## Estado Global
- **Fase Actual:** Fase 1 (Planificación, Spike `Translation` y Skeleton `project.yml`)
- **Última Fase Completada:** Fase 0 — Entorno, Reglas y Continuidad `[DONE]`
- **Modelo Activo Recomendado:** `Gemini Pro` (Agente 1 — Architect & Planner)

## Auditoría de Entorno (Fase 0)
- **Host Actual:** Windows 11 (`Win32NT 10.0.26300.0`) — `git 2.53.0`, `Python 3.12.10`, `SQLite 3.49.1 (FTS5 OK)`.
- **Herramientas macOS/Xcode:** No disponibles en Windows (`xcodegen`, `xcodebuild`, `xcrun simctl` requieren ejecución física en la Mac).
- **Estrategia Autónoma:** Construir y validar en Python/SQLite/Git el 100% del proyecto declarativo (`project.yml`, `LiveBridgeLexicon.sqlite`, `LiveBridgeCore`, `LiveBridgeKeyboard`, `LiveBridgeApp`, suites `XCTest` y `Scripts/mac_qa_pipeline.sh` con LF limpio) para compilación y despliegue inmediato en Mac + iPhone 14.

## Hitos por Fase
- [x] **Fase 0:** `.gitattributes` (LF), `.gitignore`, `.agent/rules/ios-architecture.md`, `.agent/workflows/resume-quota.md`, `AGENTS.md`, `PROGRESS.md` y Artifact `task.md`.
- [ ] **Fase 1:** Artifact `implementation_plan.md`, `ARCHITECTURE.md`, `Docs/SPIKE_TRANSLATION_EXTENSION.md`, `project.yml` y skeleton Swift compilable.
- [ ] **Fase 2:** `Scripts/build_lexicon.py` -> `Resources/LiveBridgeLexicon.sqlite` (< 8 MB, FTS5) + implementación completa de `LiveBridgeCore` y `LiveBridgeCoreTests`.
- [ ] **Fase 3:** `LiveBridgeKeyboard` (`UIInputViewController` QWERTY ES + barra inteligente + inspector + TTS) y `LiveBridgeApp` (SwiftUI onboarding + idiomas + ajustes + sandbox).
- [ ] **Fase 4:** `LiveBridgeUITests`, `Scripts/mac_qa_pipeline.sh`, auditoría estática/SQLite y `QA_REPORT.md` (pendiente corrida física `xcodebuild`/`simctl` en Mac).
- [ ] **Fase 5:** Checklist de 6 pasos para conexión USB, firma Personal Team e instalación `xcrun devicectl` en iPhone 14.

## Próximo Paso Atómico
Generar `ARCHITECTURE.md`, `Docs/SPIKE_TRANSLATION_EXTENSION.md`, el Artifact `implementation_plan.md`, `project.yml` y el skeleton base de los 4 targets de XcodeGen (Fase 1).
