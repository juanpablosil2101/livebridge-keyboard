---
description: Restricciones arquitectónicas no negociables para LiveBridge Keyboard (iOS 18+ / iPhone 14)
---

# Reglas de Arquitectura iOS — LiveBridge Keyboard

Estas reglas son **obligatorias e inquebrantables** para todos los agentes (`Architect`, `Core/NLP`, `Keyboard/SwiftUI`, `QA/Verifier`):

## 1. Gestión 100% Declarativa con XcodeGen
- `project.yml` es la **única fuente de verdad** de estructura de targets, flags de compilación, entitlements, Info.plist y recursos.
- Prohibido editar manualmente `LiveBridge.xcodeproj/project.pbxproj`. Todo cambio estructural debe aplicarse en `project.yml` seguido de `xcodegen generate`.

## 2. Presupuesto Estricto de Memoria en Keyboard Extension (< 35 MB)
- `LiveBridgeKeyboard` (`UIInputViewController`) opera bajo el límite de Jetsam de extensiones de teclado en iOS (~48–60 MB en iPhone 14). El techo operativo permitido en QA es **< 35 MB de dirty memory**.
- Reglas obligatorias de memoria:
  - SQLite (`LiveBridgeLexicon.sqlite`, < 8 MB en disco) se abre exclusivamente en modo `SQLITE_OPEN_READONLY | SQLITE_OPEN_NOMUTEX` con `PRAGMA cache_size = -512` (~512 KB) y páginas `mmap` limpias.
  - `LRUCache` acotada (máx. 64 entradas para traducciones, máx. 64 para sugerencias contextuales), con purga total inmediata en `didReceiveMemoryWarning()` y `viewWillDisappear(_:)`.
  - `LiveBridgeCore` se compila con `MACH_O_TYPE: staticlib` y `APPLICATION_EXTENSION_API_ONLY: YES` para evitar sobrecarga de `dyld` y crashes de `@rpath`.
  - Prohibido cargar diccionarios completos en `Array`/`Dictionary` en RAM o instanciar modelos ML pesados fuera de los demonios del sistema (`Translation` / `NaturalLanguage`).

## 3. Costo Operativo $0, 100% Offline y Cero API Keys
- Prohibido integrar SDKs de terceros, llamadas HTTP/REST, WebSockets, claves de API o servicios cloud.
- Solo se permiten frameworks nativos de Apple: `Translation`, `NaturalLanguage` (`NLTagger`, `NLEmbedding`), `AVFAudio` (`AVSpeechSynthesizer`, `AVAudioSession`), `UIKit` (`UIInputViewController`, `UITextChecker`), `SwiftUI` y `SQLite3`.
- En `LiveBridgeKeyboard/Info.plist`, `RequestsOpenAccess = YES` se utiliza **únicamente** para habilitar `AVAudioSession` / `AVSpeechSynthesizer` y el canal XPC del demonio local `com.apple.translationd` de iOS. Si el usuario no concede Acceso Completo, el teclado debe degradar con gracia al motor local SQLite FTS5 + `NLTagger` sin crashear.

## 4. Privacidad Estricta en `isSecureTextEntry`
- Antes de leer `textDocumentProxy.documentContextBeforeInput` o procesar cualquier pulsación, verificar `textDocumentProxy.isSecureTextEntry == true` (y tipos `.numberPad` / `.oneTimeCode` sensibles cuando corresponda).
- Cuando `isSecureTextEntry == true`:
  1. Suspender inmediatamente `TranslationEngine`, `OfflineNLPContextEngine`, `DebounceController` y `SpeechEngine`.
  2. Limpiar cualquier buffer en memoria de texto previo, traducción activa o sugerencias visibles (sin escribir en `LRUCache` ni logs).
  3. Mostrar estado visual explícito `"Campo seguro protegido — Traducción pausada"` en la barra inteligente mientras se permite teclear normalmente.

## 5. Disciplina de Terminal y Ahorro de Cuota (Prohibido Volcar Logs de Xcode)
- **PROHIBICIÓN ABSOLUTA** de imprimir la salida completa de `xcodebuild` en terminal o contexto del agente.
- Todo comando de compilación o test **debe** redirigirse a `/tmp/build.log` y filtrar únicamente errores críticos:
  ```bash
  xcodebuild ... > /tmp/build.log 2>&1 || grep -E "error:|fatal error:|failed|TEST FAILED" /tmp/build.log | tail -n 40
  ```

## 6. Compatibilidad con Firma Gratuita (*Personal Team*)
- El proyecto debe compilar, firmar e instalarse con un **Apple ID gratuito (`Personal Team`)** sin fallar por `App Groups`.
- Por defecto no se exigen `.entitlements` de pago. `SettingsStore` intenta detectar dinámicamente el contenedor `group.com.livebridge.shared` si existe y cae automáticamente a `UserDefaults.standard` + controles rápidos integrados dentro del propio teclado (`LiveBridgeKeyboard`). `LexiconRepository` carga `LiveBridgeLexicon.sqlite` directamente desde el bundle embebido.
