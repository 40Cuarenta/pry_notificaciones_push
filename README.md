# Miga Café (`pry_notificaciones_push`)

Aplicación móvil en Flutter para el **Informe 2.1: menús contextuales y notificaciones push (FCM)** junto con su **API REST en Node.js/Express**. Permite iniciar sesión, recuperar contraseña, explorar el catálogo, personalizar bebidas, registrar pedidos para recoger, gestionar estados desde el rol de personal y recibir notificaciones push tanto en segundo plano como en primer plano.

---

## Funcionalidades principales

- **Autenticación:** inicio de sesión, creación de cuenta y recuperación de contraseña (`¿Olvidaste tu contraseña?`) con Firebase Authentication.
- **Catálogo y personalización:** búsqueda, filtros por categoría, fotos y fuentes locales (`Fraunces` e `Inter`), y personalización de bebidas (tamaño, hielo, leche y extras).
- **Menús contextuales (tap en `...` y pulsación larga `onLongPress`):**
  - Selector de sucursal (`CheckedPopupMenuItem`).
  - Menú contextual en cada producto (*Personalizar / Ver detalle*, *Agregar al pedido*).
  - Menú contextual en cada pedido del cliente (*Ver seguimiento*, *Repetir pedido*).
  - Menú contextual en gestión del personal (*Marcar como en preparación / listo / entregado*, *Reenviar notificación push*).
  - Menú contextual de cuenta con correo activo, rol (*Cliente* / *Personal de cafetería*) y *Cerrar sesión*.
- **Notificaciones push (FCM + locales):**
  - Envío automático al confirmar un pedido (`registrado`) y al avanzar de estado (`preparando`, `listo`, `entregado`).
  - Notificación emergente en la barra de Android incluso con la app abierta (`flutter_local_notifications`).
  - Campana de avisos con **badge/contador de no leídos** e historial agrupado por pedido.
  - Limpieza automática en la API de tokens/FIDs vencidos o no registrados.
- **Panel de gestión del personal:** filtros `Pendientes` / `Entregados` / `Todos`, correo del cliente, estado del envío push y reenvío manual desde el menú contextual.
- **Persistencia:** carrito pendiente, sucursal y último aviso visto guardados por cuenta en `SharedPreferences`; pedidos, avisos y dispositivos en `api/datos/cafeteria.json`.

---

## Configuración previa de Firebase

1. Conserva `lib/firebase_options.dart` y `android/app/google-services.json` del proyecto Firebase (`appnotificaciones-caca5`).
2. En **Firebase Console → Authentication**, mantén activo **Correo electrónico/contraseña**. Crea una cuenta cliente y otra para personal; copia el **UID** del personal desde *Authentication → Usuarios*.
3. Habilita **Firebase Cloud Messaging API (HTTP v1)** y coloca el archivo JSON de cuenta de servicio **fuera del repositorio** (nunca dentro de `lib/` ni de Git).
4. En Android 13+, acepta el permiso de notificaciones al abrir la app por primera vez (si se rechazó, actívalo en *Ajustes → Aplicaciones → Miga Café → Notificaciones*).

---

## Cómo ejecutar el proyecto paso a paso

### Paso 1 — Iniciar la API REST (Terminal 1)

Desde la carpeta del proyecto:

```powershell
cd api
npm ci
```

**Opción rápida** (si ya tienes configurado `api/iniciar.js`):
```powershell
npm run iniciar
```

**Opción manual** (definiendo variables de entorno):
```powershell
$env:FIREBASE_PROJECT_ID = 'appnotificaciones-caca5'
$env:GOOGLE_APPLICATION_CREDENTIALS = 'C:\ruta\privada\cuenta-servicio.json'
$env:CAFETERIA_PERSONAL_UIDS = 'UID_DE_LA_CUENTA_DEL_PERSONAL'
npm start
```

Comprueba en el navegador o PowerShell que `http://127.0.0.1:8080/salud` responda `{"estado":"ok"}`.

### Paso 2 — Ejecutar la app Flutter (Terminal 2)

Tienes **3 formas** de ejecutar la aplicación según dónde la quieras probar:

#### Opción A — En el emulador `Flutter_API_36` de tu PC
```powershell
flutter pub get
flutter emulators --launch Flutter_API_36
flutter devices
flutter run -d emulator-5554
```
> En modo debug sobre Android Emulator no hace falta pasar `--dart-define=API_URL`: la app apunta automáticamente a `http://10.0.2.2:8080`, que es la dirección con la que el emulador llega a la API que corre en tu PC.

#### Opción B — En un celular Android físico conectado por USB (ej. Samsung S23+)
1. En el celular activa **Opciones de desarrollador → Depuración USB** y conéctalo por cable a la PC (acepta el aviso de confianza en pantalla).
2. Con la API encendida en la Terminal 1, ejecuta desde la raíz del proyecto:
```powershell
.\ejecutar-celular.ps1
```
El script comprueba que la API responda en `/salud`, abre el túnel USB (`adb reverse tcp:8080 tcp:8080`) y lanza la app en tu celular apuntando a `http://127.0.0.1:8080`.

> **Importante sobre desconectar el USB:** mientras la API corra solo en tu computadora (`127.0.0.1:8080`), el celular necesita seguir conectado por USB para comunicarse con ella. Si desconectas el cable, el celular ya no podrá alcanzar tu PC.

#### Opción C — APK independiente sin USB (funciona en cualquier celular y red)
Para pasar el `.apk` a cualquier teléfono y que funcione **sin cable USB y sin tu PC encendida**:
1. Despliega la carpeta `api/` en un servidor Node.js con **HTTPS** (por ejemplo Render o Railway) configurando las variables `FIREBASE_PROJECT_ID`, `GOOGLE_APPLICATION_CREDENTIALS` y `CAFETERIA_PERSONAL_UIDS`.
2. Compila el APK de producción apuntando a esa URL HTTPS (en modo `--release`, `lib/datos/cafeteria_api.dart` exige `https://` por seguridad):
```powershell
flutter build apk --release --dart-define=API_URL=https://tu-servidor-api.com
```
3. Copia `build\app\outputs\flutter-apk\app-release.apk` a tu celular e instálalo. Ese APK funcionará por WiFi o datos móviles sin cables.

---

## Cómo ver y cambiar los estados de un pedido (paso a paso)

El sistema maneja **2 roles** automáticamente según el UID de Firebase Auth:
- **Cliente:** cualquier cuenta registrada en la app cuyo UID **no** esté en `CAFETERIA_PERSONAL_UIDS`.
- **Personal de cafetería:** la cuenta cuyo UID sí fue agregado en `CAFETERIA_PERSONAL_UIDS` al iniciar la API.

### Flujo completo de demostración
1. **Aceptar notificaciones:** al abrir Miga Café por primera vez en Android 13+, pulsa **Permitir** en el aviso de notificaciones.
2. **Hacer un pedido (cuenta Cliente):**
   - Inicia sesión y en la pestaña **Menú** elige la sucursal arriba.
   - **Mantén presionada** cualquier tarjeta de producto (o pulsa el botón `...`) para abrir el **menú contextual**: elige *Personalizar* o *Agregar al pedido*.
   - Pulsa el botón flotante **Ver pedido**, revisa el carrito y toca **Confirmar pedido**.
   - Se generará el código de retiro y llegará la primera notificación push: **Pedido registrado** (aparece arriba en Android y suma al badge de la campana).
3. **Ver el estado en vivo (cuenta Cliente):**
   - En la pestaña **Pedidos**, toca el pedido (o mantén presionado / pulsa `...` → *Ver seguimiento*) para ver la barra de progreso y los 4 estados: **Registrado → En preparación → Listo → Entregado**.
   - También puedes tocar la **campana** arriba a la derecha para ver el historial agrupado por pedido y saltar directo al seguimiento.
4. **Cambiar el estado del pedido (cuenta Personal):**
   - Inicia sesión con la cuenta de personal (en otro dispositivo o cerrando sesión desde el menú `⋮` arriba a la derecha).
   - Ve a la pestaña **Pedidos** y pulsa **Gestionar pedidos**.
   - Usa los filtros **Pendientes / Entregados / Todos** para ubicar el pedido del cliente (muestra su correo y el estado del envío push).
   - **Mantén presionado** el pedido o pulsa `⋮` para abrir su **menú contextual** y selecciona:
     - **Marcar como en preparación** → dispara push al cliente.
     - **Marcar como listo** → dispara push al cliente.
     - **Marcar como entregado** → dispara push final al cliente.
     - **Reenviar notificación push** → reintenta el envío si el cliente tuvo un problema de conexión.

---

## Estructura del código

- `lib/dominio/modelos.dart`: modelos de catálogo, producto, pedido y aviso.
- `lib/datos/cafeteria_api.dart`: cliente HTTP hacia la API REST con token JWT de Firebase Auth.
- `lib/datos/carrito_local.dart`: persistencia local en `SharedPreferences` (carrito, sucursal y último aviso visto).
- `lib/datos/notificaciones_locales.dart`: notificaciones emergentes en primer plano con `flutter_local_notifications`.
- `lib/presentacion/cafeteria_viewmodel.dart`: estado reactivo (`ChangeNotifier` + `Provider`), sincronización FCM y contador `avisosSinLeer`.
- `lib/presentacion/{entrada,carta,pedidos,tema}.dart`: vistas, menús contextuales y tema visual.
- `api/{app,pedidos,almacen,servidor,iniciar}.js`: API REST Express, validación/recálculo de precios, persistencia JSON y envío FCM con Firebase Admin.

---

## Pruebas y limpieza de espacio

```powershell
flutter analyze
flutter test
npm --prefix api test
```

Para liberar los 1–3 GB temporales de compilación cuando termines de probar (sin borrar tu código):
```powershell
flutter clean
```
*(Si compilaste un APK que deseas conservar, cópialo fuera de `build/` antes de ejecutar `flutter clean`.)*

---

## Créditos de fotografías y fuentes

Fuentes `Fraunces` e `Inter` incluidas con sus licencias OFL en `assets/fuentes/`. Fotografías de Pexels: [Granos de café](https://www.pexels.com/photo/close-up-of-roasted-coffee-beans-texture-37959812/), [Flat White](https://www.pexels.com/photo/851555/), [Latte](https://www.pexels.com/photo/4669220/), [Latte con hielo](https://www.pexels.com/photo/31939227/), [Matcha](https://www.pexels.com/photo/8004561/), [Croissant](https://www.pexels.com/photo/14252812/), [Brownie](https://www.pexels.com/photo/25639472/) y [Combo](https://www.pexels.com/photo/32221080/).
# pry_notificaciones_push
