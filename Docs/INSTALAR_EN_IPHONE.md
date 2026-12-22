# Instalar LiveBridge en el iPhone desde Windows

Necesitas un iPhone con iOS 18 o posterior, un cable USB, un Apple ID y `build/LiveBridge-unsigned.ipa`.
Ese archivo no va en el repositorio: se descarga del artefacto `LiveBridge-unsigned-ipa` de GitHub Actions.

## 1. Preparar el PC
1. Instala iTunes e iCloud desde la web de Apple. Si tienes las versiones de Microsoft Store, desinstálalas antes.
2. Instala [Sideloadly](https://sideloadly.io). Es una herramienta de terceros: firma la app con tu Apple ID.
   Según su web, la contraseña solo se envía a Apple. Si prefieres no usar tu cuenta principal, usa otro Apple ID.

## 2. Instalar
1. Conecta el iPhone, desbloquéalo y pulsa **Confiar**.
2. Arrastra el `.ipa` a Sideloadly, escribe tu Apple ID y pulsa **Start**.
3. **No actives la opción de quitar extensiones (PlugIns)**: el teclado es una extensión.
4. En el iPhone: **Ajustes → Privacidad y seguridad → Modo de desarrollador**. Actívalo y reinicia.
5. **Ajustes → General → VPN y gestión de dispositivos**: confía en tu Apple ID.

## 3. Activar el teclado
1. **Ajustes → General → Teclado → Teclados → Añadir nuevo teclado → LiveBridge**.
2. Entra en LiveBridge y activa **Permitir acceso completo** (necesario para el audio).
3. Abre la app LiveBridge y descarga los idiomas español e inglés.
4. En cualquier app, mantén pulsado 🌐 y elige LiveBridge.

## 4. Primera comprobación
- Escribe «necesito ayuda», toca la traducción y luego **?** para ver el significado.
- Toca el altavoz y **0.6x** para comprobar que se oye.
- **Mantén pulsado ⇅**: aparece la memoria del teclado durante 10 segundos. La meta es menos de 35 MB.

## Límites
- Con un Apple ID gratuito la app caduca a los 7 días. Vuelve a instalarla con el mismo Apple ID.
- Una cuenta gratuita admite 3 apps instaladas de esta forma a la vez.
- Sideloadly no documenta si firma teclados con una cuenta gratuita. Queda por comprobar en el iPhone.
- iOS no muestra teclados de otras empresas en campos de contraseña ni en algunos campos cercanos a ellos.
