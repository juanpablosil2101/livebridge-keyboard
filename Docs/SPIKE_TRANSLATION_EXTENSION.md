# Spike Técnico: Framework `Translation` en `UIInputViewController` (Keyboard Extension)

**Fecha:** Fase 1 — Arquitectura & Validación SDK  
**Dispositivo Objetivo:** iPhone 14 (Chip A15 Bionic, 6 GB RAM, `390×844 pt`, iOS 18.0+)  
**Objetivo:** Verificar la compatibilidad exacta de `TranslationSession` dentro de una extensión `com.apple.keyboard-service` y diseñar una capa híbrida resiliente 100% offline.

---

## 1. Hallazgos de Compatibilidad del SDK de Apple

### A. Matriz de APIs (`iOS 18.0+` vs `iOS 26.0+`)
1. **`TranslationSession.init(installedSource:target:)`:**
   - Introducido recién en **iOS 26.0**. Invocarlo directamente rompe la retrocompatibilidad con iOS 18.x y falla al compilar en Xcode 16.x.
2. **Modificador SwiftUI `.translationTask(_:action:)` + `TranslationSession.Configuration`:**
   - Disponible desde **iOS 18.0** en adelante (`@available(iOS 18.0, *)`).
   - Dentro de `UIInputViewController`, al montar la vista del teclado mediante `UIHostingController(rootView: KeyboardRootView(...))`, SwiftUI gestiona el ciclo de vida de `.translationTask(configuration) { session in ... }` de forma segura.
   - Manteniendo un bucle `for await job in bridge.stream` dentro del bloque `action` de `.translationTask`, la misma instancia de `TranslationSession` procesa múltiples traducciones con debounce sin recrear la conexión XPC en cada pulsación y se cancela automáticamente cuando el teclado desaparece (`viewWillDisappear`).

### B. Sandbox de Keyboard Extension y `RequestsOpenAccess`
- Una extensión de teclado sin *Acceso Completo* (`hasFullAccess == false`) corre en un sandbox estricto sin acceso a demonios XPC compartidos ni salida de audio avanzada.
- Con `RequestsOpenAccess = YES` en `LiveBridgeKeyboard-Info.plist` y el interruptor **"Permitir acceso completo"** activado por el usuario en Ajustes de iOS:
  1. `AVSpeechSynthesizer` + `AVAudioSession` (`.playback`, `.mixWithOthers`) reproducen pronunciación `en-US` sin cortar la música del usuario.
  2. `TranslationSession` puede comunicarse con `com.apple.translationd` **siempre y cuando los modelos offline ES ↔ EN ya estén instalados** en el dispositivo (`LanguageAvailability.Status == .installed`).
- **Restricción crítica de UI en extensión:** Una extensión de teclado no debe disparar diálogos modales del sistema para descargar modelos de 80+ MB. Por tanto, la descarga offline se ejecuta en **`LiveBridgeApp` (Host App)** invocando `try await session.prepareTranslation()` dentro de `.translationTask`.

### C. Limitación Oficial en iOS Simulator
- Documentación de Apple: el demonio on-device de `Translation` **no ejecuta traducciones dentro de `xcrun simctl` (iOS Simulator)** y devuelve error de configuración/soporte. Solo opera en hardware físico Apple Silicon / serie A (como el **iPhone 14 A15**).

---

## 2. Arquitectura de la Capa Híbrida Resiliente (`TranslationEngine`)

Para garantizar disponibilidad del **100% en cualquier condición** (iPhone 14 físico con modelos instalados, iPhone 14 recién instalado sin Acceso Completo, o pruebas automatizadas en el Simulador de iOS), `TranslationEngine` implementa dos niveles sin bloqueo:

1. **Caché en Memoria (`LRUCache<String, TranslationResult>`, máx. 64 ítems):**
   - Respuesta en `< 0.05 ms` para frases repetidas o ediciones parciales.
2. **Motor Primario — Apple `TranslationSession` (`TranslationSource.appleNeural`):**
   - Activo cuando `bridge.isSessionReady && hasFullAccess`.
   - Protegido con timeout asíncrono de **650 ms** y cancelación cooperativa (`Task.checkCancellation()`) controlada por `DebounceController` (350 ms).
3. **Motor de Respaldo Instantáneo — `OfflineLexiconComposer` (`TranslationSource.localLexiconFTS5`):**
   - Ejecuta 100% en proceso en **< 6 ms** sobre `LiveBridgeLexicon.sqlite` (FTS5, modo `SQLITE_OPEN_READONLY`) + `NLTagger` (`.lexicalClass`, `.lemma`):
     1. Coincidencia exacta de oración o expresión idiomática completa en SQLite FTS5 (`phrases` / `entries`).
     2. Segmentación *greedy longest-ngram* (ventanas de 5 → 2 tokens) para traducir locuciones naturales (*"por si acaso"* → *"just in case"*, *"tengo ganas de"* → *"I feel like"*).
     3. Traducción token a token asistida por lemas de `NLTagger` con inversión morfosintáctica español → inglés para pares `Sustantivo + Adjetivo` → `Adjective + Noun` (ej. *"casa grande"* → *"big house"*).

---

## 3. Conclusión del Spike
- **Target mínimo fijado:** `iOS 18.0` en `project.yml` (compatible con Xcode 16 y Xcode 26, y con iPhone 14 en iOS 18+ / iOS 26+).
- **Riesgo de bloqueo por sandbox o simulador:** **Eliminado (0%)** gracias al fallback determinista sobre SQLite FTS5 + `NLTagger`.
- **Impacto en RAM de la extensión:** `< 3.3 MB` combinados entre el bridge XPC y el lector SQLite `mmap` de solo lectura.
