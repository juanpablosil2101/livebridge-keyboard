# ARCHITECTURE.md — LiveBridge Keyboard

## 1. Resumen del Sistema
**LiveBridge Keyboard** es un teclado personalizado de iOS y aplicación anfitriona construidos con tecnologías **100% nativas de Apple**, operación **100% offline**, **cero API keys** y **\$0 de costo operativo**, optimizados para **iPhone 14** (`390×844 pt`, chip A15 Bionic, iOS 18.0+).

---

## 2. Topología de Targets (`project.yml` / `XcodeGen`)

| Target | Tipo | Bundle ID Base | Rol Técnico |
| :--- | :--- | :--- | :--- |
| `LiveBridgeCore` | Static Framework (`MACH_O_TYPE: staticlib`) | `com.livebridge.keyboard.core` | Motores offline compartidos (`TranslationEngine`, `OfflineNLPContextEngine`, `LexiconRepository`, `SpeechEngine`, `DebounceController`, `LRUCache`, `SettingsStore`). Compilado con `APPLICATION_EXTENSION_API_ONLY = YES`. |
| `LiveBridgeApp` | Application (`SwiftUI`) | `com.livebridge.keyboard` | Onboarding paso a paso, descarga de modelos offline ES↔EN (`LanguageAvailability` + `.translationTask`), ajustes de barra/voz y área interactiva de pruebas. |
| `LiveBridgeKeyboard` | App Extension (`com.apple.keyboard-service`) | `com.livebridge.keyboard.extension` | `UIInputViewController` con teclado QWERTY español completo (`Ñ`, acentos, símbolos), barra inteligente (arriba/abajo), sugerencias contextuales, inspector `?` y TTS Normal/Lento. |
| `LiveBridgeCoreTests` | Unit Test Bundle (`XCTest`) | `com.livebridge.keyboard.coretests` | Pruebas unitarias de FTS5, debounce, LRU cache, traductor híbrido, NLP contextual, privacidad `isSecureTextEntry` y presupuesto de memoria. |
| `LiveBridgeUITests` | UI Test Bundle (`XCUITest`) | `com.livebridge.keyboard.uitests` | Pruebas de interfaz en simulador `iPhone 14` (onboarding, cambio de posición de barra, sandbox de escritura, campo seguro y controles de audio). |

---

## 3. Motores Offline en `LiveBridgeCore`

### 3.1 `LexiconRepository` (SQLite3 C API + FTS5)
- Base empaquetada `Resources/LiveBridgeLexicon.sqlite` (`< 8 MB` en disco, generada de forma reproducible por `Scripts/build_lexicon.py` con > 6,500 términos, frases frecuentes, categorías gramaticales, colocaciones y ejemplos bilingües EN/ES).
- Apertura estricta `SQLITE_OPEN_READONLY | SQLITE_OPEN_NOMUTEX` con `PRAGMA cache_size = -512;` y `PRAGMA mmap_size = 4194304;` para mantener el consumo de *dirty RAM* por debajo de **1 MB**.
- Búsqueda sin acentos (`unicode61 remove_diacritics 2`) por prefijo, término exacto en español o inglés y contexto semántico.

### 3.2 `TranslationEngine` (Híbrido Apple `Translation` + Fallback FTS5/NLP)
- Orquesta `DebounceController` (350 ms por defecto, cancelando `Task` previas en cada tecla).
- Consulta `LRUCache` (64 entradas) → `TranslationSessionBridge` (`.translationTask` de Apple `Translation` con timeout de 650 ms) → `OfflineLexiconComposer` (traducción por n-gramas FTS5 + lemas `NLTagger` + inversión sustantivo/adjetivo).

### 3.3 `OfflineNLPContextEngine` (Compatible con Chip A15 / Sin Apple Intelligence)
- Combina `NLTagger` (tokenización, categoría gramatical y lemas), `NLEmbedding.wordEmbedding(for: .english)` (vecinos semánticos en vector space nativo de iOS), `UITextChecker` (completado ortográfico `en_US`) y tabla de colocaciones/dominios en `LiveBridgeLexicon.sqlite` para sugerir **3 a 5 palabras o expresiones en inglés** relevantes a la frase actual.

### 3.4 `SpeechEngine` (`AVSpeechSynthesizer` + `AVAudioSession`)
- Selección automática jerárquica de la mejor voz `en-US` instalada: `.premium` > `.enhanced` > `.default` (con opción de override manual en `LiveBridgeApp`).
- Dos velocidades calibradas:
  - **Normal:** `0.50` (`AVSpeechUtteranceDefaultSpeechRate`, toque corto en parlante).
  - **Lenta (`0.6x`):** `0.30` (botón `0.6x` o pulsación larga en parlante).
- Configura `AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.mixWithOthers, .duckOthers])` y libera la sesión al concluir (`didFinish` / `didCancel`).

---

## 4. Seguridad, Privacidad y Firma Personal Team
1. **Protección de Campos Seguros (`isSecureTextEntry`):**
   - `KeyboardViewController` inspecciona `textDocumentProxy.isSecureTextEntry` en `viewWillAppear`, `textWillChange` y `textDidChange`.
   - Si es `true`, purga buffers y cachés volátiles, desactiva traducción/sugerencias/voz y muestra el banner de privacidad activa.
2. **Compatibilidad con Cuenta Gratuita (*Personal Team*):**
   - Sin dependencia dura de `App Groups`: `SettingsStore` usa `group.com.livebridge.shared` solo si el contenedor existe en runtime, con fallback transparente a `UserDefaults.standard` y toggles rápidos integrados en la barra del teclado.
