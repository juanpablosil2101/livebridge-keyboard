# PROGRESS.md — Bitácora de Continuidad (LiveBridge Keyboard)

## Estado Global
- **Fase actual:** Fase 5 — Instalación y prueba en el iPhone físico (pendiente).
- **Última fase completada:** Fase 4b — Compilación y pruebas en simulador `[DONE]`
- **Rama:** `qa/ios-build`. `main` no incluye todavía estos cambios.

## Métricas Verificadas (commit 375e501, 2026-12-22)
- GitHub Actions `iOS QA`, ejecución 50990532695: las 5 tareas en verde.
- 37 pruebas internas, 7 de pantalla y 2 con el teclado real, estas en iOS 26.2 y en iOS 18.6.
- `python Scripts/audit_project.py` → 111/111.
- App: 33 MB en simulador (tope 35).
- **Teclado: 43–53 MB en simulador, sobre la meta de 35.** Falta medirlo en el iPhone.

## Hitos por Fase
- [x] **Fases 0–3:** reglas, arquitectura, léxico FTS5, Core, teclado y app.
- [x] **Fase 4:** pruebas, scripts y auditoría local.
- [x] **Fase 4b:** compilación y pruebas en las Mac de GitHub (`.github/workflows/ios-qa.yml`).
- [ ] **Fase 5:** instalar en el iPhone con `Docs/INSTALAR_EN_IPHONE.md`.

## Decisiones que conviene recordar
- iOS no abre teclados de terceros en un campo junto a uno de contraseña: por eso «Pruebas» lo oculta.
- La memoria de la app se mide sin XCUITest, que añade unos 3,5 MB. El tope de 35 MB no cambió.
- Mantener pulsado ⇅ muestra la memoria del propio teclado.
- Si GitHub cancela una tarea por falta de Macs: `gh run rerun <id> --failed`.

## Próximo Paso Atómico
Instalar el `.ipa` en el iPhone y anotar la memoria que muestra ⇅. Si supera 35 MB o iOS cierra el teclado,
reducir memoria antes de unir a `main`.
