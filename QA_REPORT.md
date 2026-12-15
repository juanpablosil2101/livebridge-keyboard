# QA_REPORT.md — LiveBridge Keyboard

## 1. Qué está verificado (local, Windows 11 · Python 3.12 · SQLite 3.49)
`python Scripts/audit_project.py` → **103/103 verificaciones en verde (AUDIT GREEN)**

| Área | Resultado |
| :--- | :--- |
| Léxico `LiveBridgeLexicon.sqlite` | 6,719 entradas · 3.36 MB (< 8 MB) · `integrity_check = ok` · índice FTS5 completo |
| Consultas FTS5 | `reunion→meeting`, `por si acaso→just in case`, `necesito ayuda→I need help` · < 5 ms |
| Reglas de extensión | Sin `UIApplication.shared` en Core/Keyboard · sin red ni API keys en ningún módulo |
| Higiene Swift | Llaves balanceadas · un único `@main` · sin tipos duplicados |
| Memoria | SQLite read-only + `cache_size=-512` · `LRUCache` 64 · purga en `didReceiveMemoryWarning` / `viewWillDisappear` / campo seguro |
| Privacidad | `isSecureTextEntry`, `.password`, `.newPassword` y `.oneTimeCode` bloquean traducción, sugerencias y audio |
| `project.yml` | 5 targets · Core `staticlib` · `APPLICATION_EXTENSION_API_ONLY` · iOS 18.0 · sin entitlements de pago |
| Info.plist | `com.apple.keyboard-service` · `RequestsOpenAccess = YES` · `KeyboardViewController` |
| Scripts | Finales de línea LF · todo `xcodebuild` redirigido a `/tmp/*.log` |

## 2. Qué falta verificar (requiere la Mac — todavía no se ha ejecutado)
> Este equipo es Windows: aquí no existen `xcodegen`, `xcodebuild` ni `simctl`. Todavía **no** hay evidencia de compilación ni de tests en simulador.

```bash
git clone <repo> && cd InglesTeclado      # clonar (no copiar la carpeta) para conservar LF
bash Scripts/mac_qa_pipeline.sh           # xcodegen → build → unit → UI tests en iPhone 14 → memoria
```

| Paso del pipeline | Estado |
| :--- | :--- |
| `xcodegen generate` | Pendiente |
| Build Debug en el simulador iPhone 14 | Pendiente |
| `LiveBridgeCoreTests` (5 suites) | Pendiente |
| `LiveBridgeUITests` (7 tests: viewport 390×844, onboarding, barra arriba/abajo, traducción en vivo, audio Normal/0.6x, campo seguro, RAM) | Pendiente |
| RAM de la extensión < 35 MB | Pendiente — solo se puede medir en el iPhone 14 físico (Xcode → Debug Navigator) |

## 3. Limitaciones conocidas
- Apple `Translation` no hace inferencia en el Simulador: ahí los tests ejercitan el respaldo FTS5 + NLP (insignia `FTS5`).
- La calidad de traducción del respaldo offline es léxica/por frases; la traducción neuronal de Apple solo se activa en el dispositivo con el paquete ES↔EN descargado y Acceso Completo.
- Los primeros errores de compilación reales, si aparecen, saldrán en el paso 4 del pipeline; se corrigen leyendo solo `/tmp/build.log` filtrado.
