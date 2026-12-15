# PROGRESS.md — Bitácora de Continuidad (LiveBridge Keyboard)

## Estado Global
- **Fase Actual:** Fase 3 (`LiveBridgeKeyboard` UIInputViewController + `LiveBridgeApp` SwiftUI)
- **Última Fase Completada:** Fase 2 — Diccionario SQLite FTS5 y Motor `LiveBridgeCore` `[DONE]`
- **Modelo Activo Recomendado:** `Gemini Pro` (Agente 3 — Keyboard & SwiftUI Builder)

## Métricas Verificadas de Fase 2
- **Diccionario Offline:** `Resources/LiveBridgeLexicon.sqlite` — **6,719 entradas** en 10 dominios, **3.36 MB** (< 8 MB), latencia FTS5 promedio **0.123 ms**.
- **Módulos `LiveBridgeCore`:** `LRUCache`, `DebounceController`, `SettingsStore`, `LexiconRepository`, `OfflineNLPContextEngine`, `TranslationEngine` (híbrido Apple + FTS5/NLP) y `SpeechEngine` + 5 archivos en `Tests/LiveBridgeCoreTests/`.

## Hitos por Fase
- [x] **Fase 0:** Reglas `.agent/rules/ios-architecture.md`, `.agent/workflows/resume-quota.md`, `AGENTS.md`, `.gitattributes` (LF) y `task.md`.
- [x] **Fase 1:** `implementation_plan.md`, `ARCHITECTURE.md`, `Docs/SPIKE_TRANSLATION_EXTENSION.md`, `project.yml` y skeleton de 5 targets.
- [x] **Fase 2:** `Scripts/build_lexicon.py`, `Resources/LiveBridgeLexicon.sqlite` (3.36 MB) y `Sources/LiveBridgeCore/` + `Tests/LiveBridgeCoreTests/`.
- [ ] **Fase 3:** `LiveBridgeKeyboard` (QWERTY ES + Ñ/acentos + barra Top/Bottom + inspector `?` + TTS + bloqueo `isSecureTextEntry`) y `LiveBridgeApp` (Onboarding + Idiomas `.translationTask` + Ajustes + Sandbox `390×844 pt`).
- [ ] **Fase 4:** `LiveBridgeUITests`, `Scripts/mac_qa_pipeline.sh`, auditoría integral y `QA_REPORT.md` + `walkthrough.md`.
- [ ] **Fase 5:** Checklist de 6 pasos USB + `xcrun devicectl` para iPhone 14 físico.

## Próximo Paso Atómico
Implementar `Sources/LiveBridgeKeyboard/` completo y `Sources/LiveBridgeApp/` completo optimizados para iPhone 14 (`390×844 pt`).
