---
description: Topología Multi-Agente, selector de modelos Pro/Flash y protocolo operativo de LiveBridge Keyboard
---

# AGENTS.md — Orquestación Multi-Agente LiveBridge Keyboard

Proyecto iOS nativo **100% offline, $0 costo operativo y cero API keys** para **iPhone 14** (`390×844 pt`, chip A15 Bionic, iOS 18.0+).
Antes de cualquier acción, todo agente debe cumplir las reglas de [`.agent/rules/ios-architecture.md`](.agent/rules/ios-architecture.md).

---

## Topología de 4 Agentes y Selector de Modelo (Ahorro de Cuota)

Para maximizar la cuota de suscripción en Google Antigravity, opera por fases alternando entre **Gemini Pro** (razonamiento arquitectónico y código Swift complejo) y **Gemini Flash** (ciclos repetitivos de compilación, terminal, simulador y commits):

| Rol | Nombre del Agente | Modelo Recomendado | Responsabilidad Exclusiva | Cuándo Cambiar en Agent Manager |
| :--- | :--- | :--- | :--- | :--- |
| **Agente 1** | **Architect & Planner** | `Gemini Pro` | *Implementation Plan*, `ARCHITECTURE.md`, Spike de `Translation` en extensión, contrato de módulos y `project.yml` (`XcodeGen`). | Usar **Pro** en Fase 0 y Fase 1. |
| **Agente 2** | **iOS Core & Offline NLP** | `Gemini Pro` | `Scripts/build_lexicon.py` (`LiveBridgeLexicon.sqlite` FTS5 < 8 MB) y `LiveBridgeCore` (`TranslationEngine` híbrido, `OfflineNLPContextEngine`, `LexiconRepository`, `SpeechEngine`, `DebounceController`, `LRUCache`, `SettingsStore`). | Mantener **Pro** en Fase 2. |
| **Agente 3** | **Keyboard & SwiftUI Builder** | `Gemini Pro` | `LiveBridgeKeyboard` (`UIInputViewController`, QWERTY ES con Ñ/acentos, barra inteligente Top/Bottom, inspector `?`, audio Normal/Lento, bloqueo `isSecureTextEntry`) y `LiveBridgeApp` (onboarding, descarga idiomas `.translationTask`, ajustes y sandbox en vivo para iPhone 14 `390×844 pt`). | Mantener **Pro** en Fase 3. |
| **Agente 4** | **QA, Terminal & Build Verifier** | `Gemini Flash` | `xcodegen generate`, compilación silenciosa `xcodebuild > /tmp/build.log`, ejecución de Unit/UI Tests en `xcrun simctl` (iPhone 14), perfilado de memoria `< 35 MB`, commits en verde y actualización de `PROGRESS.md` y `QA_REPORT.md`. | **Cambiar a Flash** al iniciar Fase 4 (y para verificaciones de build rápidas al final de Fases 1–3). |

---

## Reglas Globales de Coordinación entre Agentes

1. **Continuidad por Estado (`PROGRESS.md`):**
   - `PROGRESS.md` nunca debe superar **80 líneas**.
   - Al retomar tras reinicio de cuota o cambio de equipo, ejecutar el flujo [`.agent/workflows/resume-quota.md`](.agent/workflows/resume-quota.md) leyendo solo `AGENTS.md` y `PROGRESS.md`.
2. **Prohibición de Logs Masivos en Terminal:**
   - Nunca ejecutar `xcodebuild` sin redirección:
     `xcodebuild ... > /tmp/build.log 2>&1 || grep -E "error:|fatal error:|failed|TEST FAILED" /tmp/build.log | tail -n 40`
3. **Aislamiento de Módulos (Cero Colisiones):**
   - `Sources/LiveBridgeCore/` + `Scripts/`: propiedad de **Agente 2** (`APPLICATION_EXTENSION_API_ONLY = YES`).
   - `Sources/LiveBridgeKeyboard/` + `Sources/LiveBridgeApp/`: propiedad de **Agente 3**.
   - `Tests/` + `Scripts/mac_qa_pipeline.sh` + `QA_REPORT.md`: propiedad compartida con **Agente 4**.
4. **Firma Compatible con Personal Team:**
   - No bloquear compilación por `App Groups` de pago; usar fallback automático a `UserDefaults.standard` y recursos SQLite embebidos en bundle.
