# QA_REPORT.md — LiveBridge Keyboard

## 1. Resultado
Commit `375e501`, 2026-12-22, [ejecución 50990532695](https://github.com/juanpablosil2101/livebridge-keyboard/actions/runs/50990532695).
Las tareas de iOS 18.6 y de pantalla se cancelaron en el primer intento por falta de Macs en GitHub y pasaron en el segundo.

| Verificación | Resultado |
| :--- | :--- |
| Compilación en Debug y Release (simulador) | Pasa |
| `LiveBridgeCoreTests` | 37 de 37 |
| `LiveBridgeUITests`, pantallas de la app | 7 de 7 |
| Teclado real en iOS 26.2 | 2 de 2 |
| Teclado real en iOS 18.6 | 2 de 2 |
| Memoria de la app (tope 35 MB) | 33 MB |
| **Memoria del teclado (meta 35 MB)** | **No cumple en simulador: 43–47 MB en iOS 18.6 y 45–53 MB en iOS 26.2** |
| Paquete `.ipa` sin firmar | Generado, 2,4 MB; incluye app, teclado y léxico |
| Auditoría local | 111 de 111 |

La prueba del teclado real lo añade desde Ajustes, escribe «Hola», obtiene «Hello», reemplaza el texto,
abre el significado, comprueba que el campo sigue visible y lee la memoria con ⇅.

## 2. Memoria del teclado
En una medición previa en iOS 18.6 (48 MB), unos 26 MB eran sobrecarga del simulador. En el resto no
apareció ninguna asignación grande propia de LiveBridge. Eso sugiere un consumo menor en el iPhone, pero no lo demuestra.

## 3. Sin verificar (requiere el iPhone)
- Memoria real del teclado: mantener pulsado ⇅.
- Traducción neuronal de Apple: el simulador usa el respaldo léxico (insignia `FTS5`).
- Que el audio se oiga: las pruebas solo comprueban los botones.
- Instalación del teclado con un Apple ID gratuito desde Windows.

## 4. Cambio de criterio en una prueba
`testMemoryBadgeWithinBudget` exigía menos de 35 MB a la app dentro de XCUITest, que añade unos 3,5 MB, y fallaba con 35,4–35,7.
Ahora `testMemoryBadgeShowsReading` comprueba que la lectura aparezca, y `mac_qa_pipeline.sh` exige
menos de 35 MB a la app sin esa herramienta.
