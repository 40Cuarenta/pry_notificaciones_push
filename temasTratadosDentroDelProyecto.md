# Temas tratados dentro del proyecto — Miga Café

> Documento técnico y académico del proyecto **`pry_notificaciones_push`** (“Miga Café”), desarrollado para el **Informe 2.1: menús contextuales y notificaciones push** de la asignatura **Desarrollo de Aplicaciones Móviles**.
>
> Este documento describe el fundamento del proyecto, las herramientas utilizadas, la arquitectura, los modelos de datos, los flujos funcionales, la API REST, la integración con Firebase Cloud Messaging (FCM), la persistencia, la seguridad, las pruebas, la configuración de ejecución, las limitaciones y las posibles mejoras. Está pensado para servir como base de un informe técnico.

---

## Tabla de contenido

1. [Ficha técnica del proyecto](#1-ficha-técnica-del-proyecto)
2. [Contexto y fundamento del proyecto](#2-contexto-y-fundamento-del-proyecto)
3. [Objetivos](#3-objetivos)
4. [Visión general funcional](#4-visión-general-funcional)
5. [Tecnologías y herramientas utilizadas](#5-tecnologías-y-herramientas-utilizadas)
6. [¿Por qué se usa Provider?](#6-por-qué-se-usa-provider)
7. [Arquitectura del sistema](#7-arquitectura-del-sistema)
8. [Estructura del repositorio](#8-estructura-del-repositorio)
9. [Modelo de dominio](#9-modelo-de-dominio)
10. [Funcionalidades detalladas](#10-funcionalidades-detalladas)
11. [Notificaciones push con Firebase Cloud Messaging](#11-notificaciones-push-con-firebase-cloud-messaging)
12. [API REST](#12-api-rest)
13. [Persistencia de datos](#13-persistencia-de-datos)
14. [Seguridad](#14-seguridad)
15. [Configuración y ejecución del proyecto](#15-configuración-y-ejecución-del-proyecto)
16. [Pruebas automatizadas](#16-pruebas-automatizadas)
17. [Interfaz, tema visual, accesibilidad e internacionalización](#17-interfaz-tema-visual-accesibilidad-e-internacionalización)
18. [Rendimiento, robustez y decisiones de diseño](#18-rendimiento-robustez-y-decisiones-de-diseño)
19. [Limitaciones y posibles mejoras](#19-limitaciones-y-posibles-mejoras)
20. [Glosario de términos](#20-glosario-de-términos)
21. [Apéndice A: descripción archivo por archivo](#21-apéndice-a-descripción-archivo-por-archivo)
22. [Apéndice B: comandos rápidos](#22-apéndice-b-comandos-rápidos)
23. [Diagramas sencillos (PlantUML)](#23-diagramas-sencillos-plantuml)
24. [Conclusiones](#24-conclusiones)

---

## 1. Ficha técnica del proyecto

| Elemento | Detalle |
|---|---|
| Nombre del paquete | `pry_notificaciones_push` |
| Nombre comercial de la aplicación | **Miga Café** |
| Tipo de proyecto | Aplicación móvil multiplataforma con backend REST |
| Framework móvil | **Flutter** (canal `stable`) |
| Lenguaje de la app | **Dart** (`sdk: ^3.13.5`) |
| Backend | **Node.js >= 22** + **Express 5** |
| Lenguaje del backend | **JavaScript** con módulos ES (`"type": "module"`) |
| Autenticación | **Firebase Authentication** (correo y contraseña) |
| Notificaciones push | **Firebase Cloud Messaging (FCM)** + `flutter_local_notifications` |
| Persistencia del servidor | Archivo JSON local (`api/datos/cafeteria.json`) |
| Persistencia del cliente | `SharedPreferences` |
| Gestión de estado en Flutter | **Provider** + `ChangeNotifier` |
| Cliente HTTP | Paquete `http` |
| Proyecto Firebase | `appnotificaciones-caca5` |
| Versión de la app | `1.0.0+1` |
| Plataforma principal probada | Android (emulador y dispositivo físico) |
| Idioma de la interfaz | Español de Ecuador (`es_EC`) |
| Repositorio | Git local (`Initial commit`, `intento1`) |

---

## 2. Contexto y fundamento del proyecto

### 2.1 Origen académico

El proyecto nace del enunciado **“Informe 2.1: Crear una aplicación móvil utilizando menús contextuales”**, cuyo objetivo es desarrollar una aplicación móvil en **Flutter** orientada a la compra de artículos o a la gestión de pedidos de una cafetería, integrando **notificaciones push mediante Firebase Cloud Messaging (FCM)**. Además, se exige construir una **API REST** que permita gestionar el envío de notificaciones desde un servidor hacia los dispositivos móviles.

Los requerimientos funcionales del informe son:

1. Implementar el inicio de sesión.
2. Visualizar un catálogo de productos.
3. Seleccionar productos y registrar una compra o pedido.
4. Enviar una notificación push al confirmar una compra.
5. Enviar notificaciones push cuando se actualice el estado del pedido: **registrado, en preparación, listo o entregado**.
6. Visualizar las notificaciones recibidas en el dispositivo móvil.

### 2.2 Problema o necesidad que resuelve

En una cafetería con pedidos para recoger, el cliente necesita:

- Consultar la carta y personalizar bebidas.
- Saber cuánto tardará y en qué sucursal retirar.
- Recibir avisos oportunos cuando su pedido cambia de estado, sin tener que refrescar manualmente la aplicación.
- Conservar su carrito si cierra la app.
- Revisar un historial de avisos.

El personal de cafetería necesita:

- Ver los pedidos pendientes y entregados.
- Conocer el correo del cliente y el estado del envío push.
- Avanzar el estado del pedido de forma controlada.
- Reenviar una notificación si el cliente no la recibió.

Miga Café cubre ese flujo completo: **catálogo → carrito → pedido → seguimiento → notificación push → gestión por parte del personal**.

### 2.3 Alcance implementado

El proyecto incluye:

- Aplicación Flutter con autenticación, catálogo, personalización, carrito, pedidos, seguimiento, bandeja de avisos, panel de personal y menús contextuales.
- API REST en Node.js/Express con autenticación Firebase, validación y recálculo de precios, persistencia JSON, envío FCM y limpieza de dispositivos inválidos.
- Integración completa con Firebase Authentication y Firebase Cloud Messaging.
- Notificaciones locales para mostrar avisos incluso con la app abierta en Android.
- Pruebas automatizadas de Flutter y del backend.

### 2.4 Correspondencia entre requerimientos y solución

| Requerimiento del informe | Implementación en el proyecto |
|---|---|
| Inicio de sesión | `AccesoView` en `lib/presentacion/entrada.dart` con `FirebaseAuth.signInWithEmailAndPassword`, creación de cuenta y recuperación de contraseña. |
| Catálogo de productos | `CartaView` en `lib/presentacion/carta.dart`, leyendo `assets/catalogo.json`. |
| Seleccionar productos y registrar pedido | Carrito en `CafeteriaViewModel`, pantalla `CarritoView` y `POST /api/pedidos`. |
| Notificación push al confirmar compra | El backend crea el aviso `registrado` y ejecuta `intentarEnvio()` con Firebase Admin. |
| Notificaciones en cada cambio de estado | `PATCH /api/pedidos/:id/estado` genera avisos `preparando`, `listo` y `entregado`. |
| Visualizar notificaciones recibidas | Campana con badge, historial agrupado por pedido y notificaciones locales en primer plano. |
| Menús contextuales | Selector de sucursal, menú por producto, menú por pedido del cliente, menú de gestión del personal y menú de cuenta. |
| API REST de notificaciones | Backend Express con endpoints de panel, gestión, pedidos, avisos y dispositivos. |

---

## 3. Objetivos

### 3.1 Objetivo general

Desarrollar una aplicación móvil en Flutter para la gestión de pedidos de una cafetería, con autenticación, catálogo, personalización de productos, carrito, seguimiento de estados y notificaciones push enviadas desde una API REST propia mediante Firebase Cloud Messaging.

### 3.2 Objetivos específicos

- Implementar autenticación segura con Firebase Authentication.
- Construir un catálogo local con búsqueda, filtros y personalización de bebidas.
- Gestionar un carrito persistente por cuenta mediante `SharedPreferences`.
- Registrar pedidos idempotentes y validados en el servidor.
- Enviar notificaciones push en los cuatro estados del pedido.
- Mostrar notificaciones en primer plano, segundo plano y al abrir la app desde una notificación.
- Implementar roles de cliente y personal de cafetería.
- Permitir al personal avanzar estados y reenviar avisos.
- Mantener un historial de avisos agrupado por pedido con contador de no leídos.
- Documentar y probar el flujo completo.

---

## 4. Visión general funcional

### 4.1 Roles

El sistema maneja **dos roles** determinados por el UID de Firebase Authentication:

| Rol | Criterio | Funcionalidades |
|---|---|---|
| **Cliente** | Cualquier usuario autenticado cuyo UID **no** esté en `CAFETERIA_PERSONAL_UIDS`. | Catálogo, personalización, carrito, pedidos, seguimiento, avisos. |
| **Personal de cafetería** | Usuario cuyo UID **sí** está en `CAFETERIA_PERSONAL_UIDS` al iniciar la API. | Todo lo del cliente y, además, panel de gestión de pedidos, cambio de estados y reenvío de avisos. |

El backend devuelve el campo `personal: true/false` en `GET /api/panel`, y la app lo usa para mostrar u ocultar el botón **Gestionar pedidos**.

### 4.2 Flujo de usuario cliente

1. Abre la app → se solicita permiso de notificaciones (una vez por instalación).
2. Inicia sesión o crea una cuenta.
3. Elige sucursal desde el menú contextual superior.
4. Explora la carta, busca y filtra por categoría.
5. Toca un producto para personalizarlo o usa el menú `...` / pulsación larga.
6. Agrega productos al pedido.
7. Revisa el carrito y confirma el pedido.
8. Recibe notificación **Pedido registrado**.
9. Consulta el seguimiento (Registrado → En preparación → Listo → Entregado).
10. Recibe notificaciones en cada avance y las revisa en la campana.
11. Retira el pedido con el código generado.

### 4.3 Flujo de usuario personal

1. Inicia sesión con la cuenta configurada como personal.
2. En la pestaña **Pedidos** pulsa **Gestionar pedidos**.
3. Filtra por **Pendientes**, **Entregados** o **Todos**.
4. Abre el menú contextual de un pedido (`...` o pulsación larga).
5. Marca como **en preparación**, **listo** o **entregado**.
6. Opcionalmente reenvía la notificación push.
7. El cliente recibe el aviso correspondiente.

---

## 5. Tecnologías y herramientas utilizadas

### 5.1 Resumen de tecnologías

| Tecnología / herramienta | Versión | Uso en el proyecto |
|---|---|---|
| Flutter | Canal stable (revisión `5fc3468…`) | Framework de interfaz multiplataforma. |
| Dart | `^3.13.5` | Lenguaje de la aplicación. |
| `firebase_core` | `5.2.0` | Inicialización de Firebase. |
| `firebase_auth` | `7.1.0` | Registro, inicio de sesión, recuperación y sesión. |
| `firebase_messaging` | `17.1.0` | Recepción de notificaciones push FCM y registro de instalación. |
| `flutter_local_notifications` | `21.0.0` | Notificación visible en Android con la app abierta. |
| `provider` | `6.1.5+1` | Inyección y gestión reactiva del estado. |
| `http` | `1.6.0` | Cliente HTTP hacia la API REST. |
| `shared_preferences` | `2.5.6` | Persistencia local del carrito, sucursal, avisos vistos y permiso consultado. |
| `cupertino_icons` | `1.0.9` | Iconografía de estilo iOS. |
| `flutter_localizations` | SDK | Localización en español (`es_EC`). |
| `flutter_lints` | `6.0.0` | Reglas de análisis estático. |
| Node.js | `>= 22` | Entorno del backend. |
| Express | `5.3.0` instalado (`^5.1.0`) | Framework HTTP de la API REST. |
| `firebase-admin` | `13.10.0` instalado (`^13.6.0`) | Verificación de tokens y envío FCM desde el servidor. |
| Android Gradle Plugin | `9.1.0` | Compilación Android. |
| Kotlin | `2.4.0` | Compilación Android. |
| Google Services Gradle Plugin | `4.6.0` | Integración de `google-services.json`. |
| Firebase BoM | `35.2.0` | Gestión de dependencias Android de Firebase. |
| Java | 17 | Compatibilidad de compilación Android. |
| Android SDK | `minSdk = 24`, `compileSdk`/`targetSdk` de Flutter | Plataforma Android objetivo. |
| Git | — | Control de versiones. |
| PowerShell | — | Scripts de ejecución en Windows. |

### 5.2 Flutter y Dart

**Flutter** permite construir una sola base de código para Android, iOS, web, Windows, macOS y Linux. En este proyecto se aprovecha para:

- Componer la interfaz con widgets Material 3.
- Gestionar navegación con rutas nombradas.
- Consumir servicios HTTP y Firebase.
- Ejecutar pruebas de widgets.

**Dart** aporta:

- Tipado estático y *null safety*.
- Programación asíncrona con `Future`, `Stream` y `async/await`.
- Clases inmutables y constructores de fábrica para el modelo de dominio.
- *Pattern matching* y *records* (usados, por ejemplo, en `Borrador` y en los `switch` de la interfaz).

### 5.3 Firebase

Firebase se usa en tres frentes:

1. **Firebase Authentication**: cuentas por correo y contraseña, sesión persistente, envío de correo de restablecimiento y obtención de tokens JWT.
2. **Firebase Cloud Messaging (FCM)**: entrega de notificaciones push a los dispositivos.
3. **Firebase Admin SDK** (solo backend): validación de tokens y envío de mensajes con la API HTTP v1.

El proyecto de Firebase es `appnotificaciones-caca5`. La configuración pública del cliente está en:

- `lib/firebase_options.dart` (generado por FlutterFire CLI).
- `android/app/google-services.json`.
- `firebase.json` (metadatos de FlutterFire).

La **cuenta de servicio** (secreto del servidor) **no** se versiona; se entrega por variable de entorno y está excluida por `.gitignore`.

### 5.4 Backend Node.js y Express

El backend es una API REST con módulos ES. Se eligió Node.js porque:

- Firebase Admin SDK tiene soporte oficial.
- Express permite definir rutas de forma simple.
- El enunciado pide una API REST que gestione el envío de notificaciones.
- El ecosistema permite desplegar fácilmente en Render, Railway, Fly.io, etc.

Dependencias principales del backend:

```json
{
  "express": "^5.1.0",
  "firebase-admin": "^13.6.0"
}
```

Scripts disponibles:

```json
{
  "start": "node servidor.js",
  "iniciar": "node iniciar.js",
  "test": "node --test"
}
```

### 5.5 Otras librerías y recursos

- **`flutter_local_notifications`**: crea un canal Android llamado `miga_pedidos` con importancia y prioridad altas, para mostrar una notificación emergente incluso cuando la app está en primer plano (FCM por sí solo no muestra notificación visual en primer plano en Android).
- **`provider`**: ver sección 6.
- **`http`**: cliente HTTP usado por `CafeteriaApi`, con tiempos de espera de 12 s para el token y 25 s para la solicitud.
- **`shared_preferences`**: almacenamiento clave-valor local.
- **Fuentes locales**: `Fraunces` para títulos e `Inter` para el resto, con licencias OFL en `assets/fuentes/`.
- **Fotografías**: imágenes locales en `assets/fotos/`, provenientes de Pexels según los créditos del `README.md`.
- **Catálogo local**: `assets/catalogo.json`.

### 5.6 Herramientas de desarrollo

- **Android Studio / IntelliJ IDEA** (archivos `.idea/`, `.iml`).
- **Flutter CLI** (`flutter pub get`, `flutter run`, `flutter test`, `flutter analyze`, `flutter build apk`).
- **Node.js / npm** (`npm ci`, `npm start`, `npm test`).
- **adb** para dispositivos físicos y `adb reverse` para el túnel USB.
- **PowerShell** para el script `ejecutar-celular.ps1`.
- **Firebase Console** para Authentication y Cloud Messaging.
- **Git** para control de versiones.

---

## 6. ¿Por qué se usa Provider?

### 6.1 El problema que resuelve

En Flutter, el estado puede manejarse con `setState` dentro de un widget. Sin embargo, en Miga Café hay estado que se comparte entre pantallas y que cambia por eventos externos:

- El carrito, la sucursal y el total.
- La lista de pedidos y avisos.
- El rol (`personal`) y el estado de carga.
- El contador de avisos no leídos.
- El estado de confirmación del pedido.
- El estado de vinculación push.
- La navegación disparada por una notificación.

Si todo eso viviera en un `State` de un widget, habría que “pasar” callbacks y datos por múltiples niveles del árbol, y las pantallas se acoplarían entre sí. **Provider** resuelve dos problemas a la vez:

1. **Inyección de dependencias**: expone una instancia de `CafeteriaViewModel` a todo el subárbol de widgets.
2. **Reactividad**: cuando el modelo llama a `notifyListeners()`, los widgets que lo observan se reconstruyen automáticamente.

### 6.2 Implementación concreta en el proyecto

En `lib/main.dart`:

```dart
return ChangeNotifierProvider(
  key: ValueKey(usuario.uid),
  create: (_) => CafeteriaViewModel(
    widget.catalogo,
    CafeteriaApi(() => usuario.getIdToken()),
    usuario.uid,
    carritoLocal: widget.carritoLocal,
  )..iniciar(_permisoInicial),
  child: MaterialApp(...),
);
```

Puntos importantes:

- **`ChangeNotifierProvider`** crea y provee el `CafeteriaViewModel`.
- **`key: ValueKey(usuario.uid)`** garantiza que, al cambiar de cuenta, se cree un modelo nuevo y se destruya el anterior. Esto evita mezclar carrito, pedidos o avisos entre usuarios.
- **`create`** construye el modelo con el catálogo, el cliente API autenticado y el UID.
- **`..iniciar(...)`** arranca la carga inicial, el temporizador de refresco y la escucha de FCM.
- El `MaterialApp` completo queda dentro del provider, de modo que todas las rutas (carrito, seguimiento) pueden acceder al modelo.

En los widgets:

```dart
final vm = context.watch<CafeteriaViewModel>(); // escucha cambios
final vm = context.read<CafeteriaViewModel>(); // solo lee, no escucha
context.read<CafeteriaViewModel>().agregar(...);
```

- **`context.watch<T>()`** se usa cuando el widget debe reconstruirse al cambiar el modelo (por ejemplo, la carta, el carrito, la campana, el panel de gestión).
- **`context.read<T>()`** se usa para invocar acciones sin suscribirse a cambios (por ejemplo, agregar un producto o confirmar un pedido).

### 6.3 Ventajas que aporta Provider en este proyecto

| Ventaja | Aplicación concreta |
|---|---|
| Separación de responsabilidades | La lógica de negocio y las llamadas HTTP viven en `CafeteriaViewModel`; las vistas solo dibujan y disparan acciones. |
| Estado compartido | Carta, carrito, pedidos, avisos y rol se comparten entre pestañas y rutas sin pasar parámetros manualmente. |
| Reactividad automática | El badge, el total del carrito, la lista de pedidos y los avisos se actualizan solos tras `notifyListeners()`. |
| Ciclo de vida controlado | El modelo se crea al iniciar sesión y se destruye al cambiar de cuenta; `dispose()` cancela timers, suscripciones y cierra el cliente HTTP. |
| Testabilidad | En las pruebas se inyecta un `CafeteriaApi` con `MockClient` o un modelo construido manualmente. |
| Menos acoplamiento | Las vistas no conocen Firebase Auth ni FCM directamente; el modelo encapsula esas dependencias. |
| Escalabilidad razonable | Agregar una nueva pantalla que necesite el carrito o los pedidos no requiere reestructurar el árbol. |

### 6.4 Por qué Provider y no otra alternativa

| Alternativa | Motivo por el que no se eligió |
|---|---|
| `setState` local | No comparte estado entre pestañas/rutas y obliga a elevar el estado y los callbacks. |
| `InheritedWidget` manual | Provider es una capa más ergonómica sobre `InheritedWidget`; hacerlo a mano sería más verboso y propenso a errores. |
| Riverpod | Es una alternativa moderna y válida, pero Provider es más simple para el tamaño del proyecto y ya es un estándar ampliamente documentado. |
| Bloc | Introduce eventos, estados y *streams* con más ceremonia de la necesaria para este alcance. |
| GetX | Mezcla navegación, estado y dependencias en un solo paquete con opiniones fuertes; Provider es más neutro. |

En resumen: **Provider se usa porque el proyecto necesita un estado compartido, reactivo y fácil de probar, con una curva de aprendizaje baja y sin introducir una arquitectura excesivamente compleja**. Es la opción adecuada para el tamaño y los requisitos del Informe 2.1.

---

## 7. Arquitectura del sistema

### 7.1 Estilo arquitectónico

El proyecto sigue una **arquitectura por capas** con una separación cercana a **MVVM (Model–View–ViewModel)** en el cliente Flutter:

- **Dominio / Modelo**: clases puras del negocio (`Producto`, `Sucursal`, `Catalogo`, `OpcionesBebida`, `LineaPedido`, `Pedido`, `Aviso`).
- **Datos**: acceso a servicios externos y persistencia (`CafeteriaApi`, `CarritoLocal`, `NotificacionesLocales`, `firebase_options.dart`).
- **Presentación / ViewModel**: `CafeteriaViewModel` concentra el estado y la lógica; las vistas (`entrada`, `carta`, `pedidos`, `tema`) solo construyen la interfaz.
- **Backend**: API REST en capas de ruta/controlador, dominio de pedidos, almacenamiento y servicios Firebase.

### 7.2 Diagrama de componentes

```mermaid
flowchart LR
    subgraph Movil["Aplicación Flutter (Miga Café)"]
        UI["Vistas / Widgets\nentrada.dart · carta.dart · pedidos.dart · tema.dart"]
        VM["CafeteriaViewModel\nChangeNotifier"]
        API["CafeteriaApi\nHTTP + Bearer Token"]
        LOCAL["CarritoLocal\nSharedPreferences"]
        NOTI["NotificacionesLocales\nflutter_local_notifications"]
        FA["Firebase Auth"]
        FM["Firebase Messaging"]
    end

    subgraph Backend["API REST Node.js / Express"]
        EX["Express Routes\n/salud · /api/*"]
        AUTH["Middleware de autenticación\nverifyIdToken"]
        DOM["Dominio\npedidos.js\nvalidación y precios"]
        STORE["Almacen\nJSON transaccional"]
        ADMIN["Firebase Admin\nAuth + Messaging"]
    end

    subgraph Nube["Firebase"]
        FBA["Authentication"]
        FCM["Cloud Messaging"]
    end

    UI -->|watch/read| VM
    VM --> API
    VM --> LOCAL
    VM --> NOTI
    VM --> FM
    UI --> FA
    API -->|HTTPS + JWT| EX
    EX --> AUTH
    AUTH --> ADMIN
    EX --> DOM
    EX --> STORE
    EX -->|send FCM| ADMIN
    ADMIN --> FBA
    ADMIN --> FCM
    FCM -->|push| FM
```

### 7.3 Capa de dominio (Flutter)

Ubicación: `lib/dominio/modelos.dart`.

Responsabilidades:

- Representar productos, sucursales, catálogo, opciones, líneas de pedido, pedidos y avisos.
- Parsear JSON del servidor y del catálogo local.
- Calcular costos y subtotales.
- Formatear dinero en centavos.
- Definir los estados válidos y sus nombres visibles.

### 7.4 Capa de datos (Flutter)

| Archivo | Responsabilidad |
|---|---|
| `lib/datos/cafeteria_api.dart` | Cliente HTTP hacia la API. Añade `Authorization: Bearer <token>`, serializa JSON, maneja tiempos de espera y traduce errores. |
| `lib/datos/carrito_local.dart` | Persistencia del carrito, sucursal, solicitud de idempotencia y último aviso visto por UID. |
| `lib/datos/notificaciones_locales.dart` | Inicializa el plugin y muestra notificaciones locales en Android. |
| `lib/firebase_options.dart` | Opciones de Firebase por plataforma generadas por FlutterFire CLI. |

### 7.5 Capa de presentación (Flutter)

| Archivo | Responsabilidad |
|---|---|
| `lib/main.dart` | Arranque, inicialización de Firebase, carga del catálogo, `StreamBuilder` de sesión, provider, rutas y solicitud inicial de permisos. |
| `lib/rutas.dart` | Constantes de rutas: `/carrito` y `/seguimiento`. |
| `lib/presentacion/cafeteria_viewmodel.dart` | Estado reactivo, carga del panel, carrito, confirmación, gestión, FCM, avisos, ciclo de vida. |
| `lib/presentacion/entrada.dart` | Login, registro, recuperación de contraseña, estructura principal con pestañas, campana, menú de cuenta y cierre de sesión. |
| `lib/presentacion/carta.dart` | Catálogo, búsqueda, filtros, tarjetas, menús contextuales y personalización. |
| `lib/presentacion/pedidos.dart` | Carrito, lista de pedidos, seguimiento, avisos, gestión del personal y menús contextuales. |
| `lib/presentacion/tema.dart` | Paleta, tipografía, componentes visuales reutilizables y helper de mensajes. |

### 7.6 Capa backend

| Archivo | Responsabilidad |
|---|---|
| `api/servidor.js` | Punto de entrada real: inicializa Firebase Admin, crea el almacén, lee UIDs de personal, crea la app y escucha en un puerto. |
| `api/iniciar.js` | Script de conveniencia: localiza la cuenta de servicio, valida el JSON, obtiene el UID del personal y arranca `servidor.js`. |
| `api/app.js` | Define rutas, middleware de autenticación, autorización por rol, validaciones, avisos y envío FCM. |
| `api/pedidos.js` | Dominio de pedidos: carga el catálogo, valida productos/opciones, recalcula precios y comprueba transiciones de estado. |
| `api/almacen.js` | Persistencia JSON con cola de escritura, archivo temporal y `rename` atómico. |
| `api/datos/cafeteria.json` | Base de datos local de pedidos, avisos y dispositivos (no versionada). |
| `api/datos/ejecucion-local.json` | Guarda el UID del personal para el script `npm run iniciar` (no versionado). |

### 7.7 Flujo de datos general

```mermaid
sequenceDiagram
    participant U as Usuario
    participant UI as Flutter UI
    participant VM as CafeteriaViewModel
    participant API as CafeteriaApi
    participant S as API Express
    participant FB as Firebase Admin
    participant FCM as FCM
    participant D as Dispositivo

    U->>UI: Confirma pedido
    UI->>VM: confirmar()
    VM->>API: POST /api/pedidos (JWT)
    API->>S: Verifica token y valida datos
    S->>S: Recalcula precios y guarda pedido
    S-->>API: 201 { pedido }
    API-->>VM: Pedido creado
    VM-->>UI: Carrito vacío + seguimiento
    S->>FB: send(notification + data)
    FB->>FCM: Mensaje push
    FCM->>D: Notificación
    D-->>UI: onMessage / local notification
    VM->>API: GET /api/panel
    API-->>VM: Pedidos + avisos actualizados
```

### 7.8 Decisiones de diseño destacadas

- **Precios en centavos enteros** para evitar errores de coma flotante.
- **Recálculo de precios en el servidor** para no confiar en el cliente.
- **Idempotencia de pedidos** mediante un identificador de solicitud generado en el cliente.
- **Persistencia JSON transaccional** con escritura atómica.
- **Tokens FID hasheados como clave** de almacenamiento de dispositivos.
- **Un ViewModel por cuenta** mediante `ValueKey(usuario.uid)`.
- **Refresco periódico silencioso** cada 18 segundos mientras la app está en primer plano, además de refresco por push, por ciclo de vida y por gesto de tirar para actualizar.
- **Notificaciones locales** para garantizar visibilidad en primer plano en Android.
- **Separación de roles en el servidor**, no solo en la interfaz.

---

## 8. Estructura del repositorio

```text
pry_notificaciones_push/
├── android/                     # Proyecto Android (Gradle, manifiesto, google-services.json)
├── api/                         # API REST Node.js/Express
│   ├── datos/
│   │   ├── cafeteria.json       # Pedidos, avisos y dispositivos (no versionado)
│   │   └── ejecucion-local.json # UID de personal para npm run iniciar (no versionado)
│   ├── almacen.js               # Persistencia JSON transaccional
│   ├── app.js                   # Rutas y lógica HTTP
│   ├── app.test.js              # Pruebas de integración de la API
│   ├── iniciar.js               # Arranque con cuenta de servicio
│   ├── package.json
│   ├── pedidos.js               # Dominio y validación de pedidos
│   ├── pedidos.test.js          # Pruebas unitarias del dominio
│   ├── servidor.js              # Entrada real del servidor
│   └── node_modules/            # Dependencias instaladas
├── assets/
│   ├── catalogo.json            # Catálogo de productos y personalización
│   ├── fotos/                   # Imágenes de productos y fondo
│   └── fuentes/                 # Fraunces e Inter + licencias OFL
├── ios/                         # Proyecto iOS
├── lib/
│   ├── datos/
│   │   ├── cafeteria_api.dart
│   │   ├── carrito_local.dart
│   │   └── notificaciones_locales.dart
│   ├── dominio/
│   │   └── modelos.dart
│   ├── presentacion/
│   │   ├── cafeteria_viewmodel.dart
│   │   ├── carta.dart
│   │   ├── entrada.dart
│   │   ├── pedidos.dart
│   │   └── tema.dart
│   ├── firebase_options.dart
│   ├── main.dart
│   └── rutas.dart
├── linux/                       # Proyecto Linux
├── macos/                       # Proyecto macOS
├── test/
│   ├── carrito_local_test.dart
│   └── widget_test.dart
├── web/                         # Proyecto web
├── windows/                     # Proyecto Windows
├── analysis_options.yaml
├── ejecutar-celular.ps1         # Script para dispositivo físico con adb reverse
├── firebase.json
├── pubspec.yaml
├── pubspec.lock
├── README.md
└── Informe 2 Menus.docx         # Enunciado del informe
```

---

## 9. Modelo de dominio

Archivo: `lib/dominio/modelos.dart`.

### 9.1 Tipos y constantes

```dart
typedef Json = Map<String, dynamic>;

const estados = ['registrado', 'preparando', 'listo', 'entregado'];
const nombresEstado = ['Registrado', 'En preparación', 'Listo', 'Entregado'];

String dinero(int centavos) => '\$${(centavos / 100).toStringAsFixed(2)}';
```

- Los estados se manejan como cadenas canónicas en minúsculas.
- `nombresEstado` contiene las etiquetas visibles.
- `dinero()` convierte centavos a un string con formato `$0.00`.

### 9.2 `Producto`

Representa un artículo del catálogo:

| Campo | Tipo | Descripción |
|---|---|---|
| `id` | `String` | Identificador único (`flat-white`, `latte`, etc.). |
| `nombre` | `String` | Nombre visible. |
| `descripcion` | `String` | Descripción comercial. |
| `categoria` | `String` | Categoría para filtros. |
| `foto` | `String` | Nombre del archivo en `assets/fotos/`. |
| `precio` | `int` | Precio base en centavos. |
| `bebida` | `bool` | Indica si admite personalización. |
| `frio` | `bool` | Indica si por defecto se sirve con hielo. |
| `temporada` | `bool` | Marca productos de temporada. |

### 9.3 `Sucursal`

| Campo | Tipo | Descripción |
|---|---|---|
| `id` | `String` | `centro` o `campus`. |
| `nombre` | `String` | `Local Centro` o `Local Campus`. |
| `minutos` | `int` | Tiempo estimado de preparación/recogida. |

### 9.4 `Catalogo`

Agrupa:

- `productos`: lista inmutable de `Producto`.
- `sucursales`: lista inmutable de `Sucursal`.
- `tamanos`, `leches`, `extras`: mapas de opciones y costos adicionales.
- `buscar(String id)`: búsqueda por identificador.

El catálogo se carga desde `assets/catalogo.json` tanto en Flutter como en el backend. El servidor usa el mismo archivo para validar y recalcular precios.

### 9.5 `OpcionesBebida`

Representa la personalización de una bebida:

- `tamano` (`Chico`, `Mediano`, `Grande`).
- `leche` (`Entera`, `Deslactosada`, `Avena`, `Almendra`).
- `temperatura` (`Caliente`, `Con hielo`).
- `extras` (lista de extras seleccionados).

Métodos:

- `resumen`: texto legible, por ejemplo `Mediano · Caliente · Avena · Vainilla`.
- `costo(Catalogo)`: suma los costos de tamaño, leche y extras.
- `aJson()`: serialización para enviar al servidor.
- `desdeJson()`: restauración desde JSON.

Los extras se ordenan al construirse, lo que produce una **clave canónica** y permite fusionar líneas equivalentes.

### 9.6 `LineaPedido`

Representa una línea del carrito:

- `producto`, `cantidad`, `opciones`.
- `clave`: `producto.id|resumen de opciones`.
- `unitario(Catalogo)`: precio del producto + costo de opciones.
- `subtotal(Catalogo)`: unitario × cantidad.
- `conCantidad(nueva)`: copia con otra cantidad.
- `aJson()`: envía `producto`, `cantidad` y, si aplica, `opciones`.

### 9.7 `Pedido`

Modelo de un pedido devuelto por el servidor:

| Campo | Tipo | Descripción |
|---|---|---|
| `id` | `String` | Hash SHA-256 de 64 caracteres. |
| `codigo` | `String` | Código de retiro de 4 dígitos. |
| `nombreSucursal` | `String` | Sucursal de recogida. |
| `estado` | `String` | `registrado`, `preparando`, `listo` o `entregado`. |
| `clienteCorreo` | `String` | Correo del cliente (visible para el personal). |
| `ultimoAvisoId` | `String` | Último aviso asociado (calculado en gestión). |
| `ultimoEnvio` | `String` | Estado del último envío push. |
| `creado` | `DateTime` | Fecha en hora local. |
| `total` | `int` | Total en centavos. |
| `items` | `List<Json>` | Líneas con nombre, cantidad y unitario. |

Propiedades calculadas:

- `paso`: índice del estado actual en `estados`.
- `estadoVisible`: etiqueta legible del estado.

### 9.8 `Aviso`

Representa una notificación almacenada en la bandeja:

| Campo | Tipo | Descripción |
|---|---|---|
| `pedidoId` | `String` | Pedido al que pertenece. |
| `titulo` | `String` | Título del aviso. |
| `cuerpo` | `String` | Texto, por ejemplo `Pedido #1234 · Local Centro`. |
| `estado` | `String` | Estado que originó el aviso. |
| `creado` | `DateTime` | Fecha en hora local. |

### 9.9 Catálogo de ejemplo

`assets/catalogo.json` define:

- **Sucursales**: `Local Centro` (8 min), `Local Campus` (12 min).
- **Tamaños**: Chico +$0, Mediano +$0.50, Grande +$1.00.
- **Leches**: Entera y Deslactosada +$0, Avena y Almendra +$0.50.
- **Extras**: Shot extra +$0.75, Vainilla +$0.25, Caramelo +$0.25.
- **Productos**: Flat White, Latte de la casa, Latte con hielo, Matcha Latte, Croissant, Brownie de cacao y Combo Croissant + Latte.

Ejemplo de producto:

```json
{
  "id": "flat-white",
  "nombre": "Flat White",
  "descripcion": "Espresso doble con leche sedosa y notas de cacao.",
  "categoria": "Café caliente",
  "precio": 350,
  "bebida": true,
  "foto": "flat-white.jpg"
}
```

---

## 10. Funcionalidades detalladas

### 10.1 Arranque de la aplicación

`lib/main.dart` ejecuta:

1. `WidgetsFlutterBinding.ensureInitialized()`.
2. `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)`.
3. Registro del manejador de mensajes en segundo plano:
   ```dart
   FirebaseMessaging.onBackgroundMessage(avisoEnSegundoPlano);
   ```
4. Carga de `assets/catalogo.json`.
5. Apertura de `CarritoLocal` con `SharedPreferences`.
6. `runApp(MigaApp(...))`.

Si algo falla, se muestra una pantalla de error controlada:

> “No se pudo iniciar Miga. Revisa la configuración de Firebase.”

El manejador de segundo plano está anotado con `@pragma('vm:entry-point')` para que el compilador no lo elimine.

### 10.2 Autenticación

Archivo: `lib/presentacion/entrada.dart`.

Funcionalidades:

- **Iniciar sesión** con correo y contraseña.
- **Crear cuenta** con correo y contraseña.
- **Recuperar contraseña** mediante diálogo y `sendPasswordResetEmail`.
- Validación de correo con expresión regular.
- Contraseña mínima de 6 caracteres.
- Mostrar/ocultar contraseña.
- Autofill para correo y contraseña.
- Manejo de errores de Firebase:
  - Credenciales inválidas.
  - Correo ya en uso.
  - Correo inválido.
  - Contraseña débil.
  - Operación no permitida.
  - Error de red.
  - Demasiados intentos.
- Mensajes accesibles con `Semantics(liveRegion: true)`.
- Prefijo visual con imagen de granos de café y degradado.

La sesión se observa con:

```dart
StreamBuilder<User?>(
  stream: auth.authStateChanges(),
  initialData: auth.currentUser,
  ...
)
```

Si no hay usuario, se muestra `AccesoView`; si hay usuario, se crea el provider y se muestra `CafeteriaView`.

### 10.3 Permiso de notificaciones

En `_MigaAppState._solicitarPermisoInicial()`:

- Se ejecuta después del primer frame (`endOfFrame`).
- No se ejecuta en web.
- Usa la clave `miga.permiso_notificaciones_consultado` para no preguntar repetidamente.
- Consulta `getNotificationSettings()`.
- Si el estado es `denied` o `notDetermined`, llama a `requestPermission()`.
- Guarda que ya se consultó.

En Android 13+ también se declara `POST_NOTIFICATIONS` en el manifiesto.

### 10.4 Catálogo y búsqueda

Archivo: `lib/presentacion/carta.dart`.

- `CartaView` obtiene los productos del catálogo.
- Categorías dinámicas: `Todo` + categorías únicas.
- Búsqueda por nombre y descripción, insensible a mayúsculas.
- `ChoiceChip` para filtrar por categoría.
- `GridView` responsivo:
  - 1 columna si el texto está muy escalado o el ancho es menor a 320.
  - 3 columnas si el ancho es mayor o igual a 620.
  - 2 columnas en el caso normal.
- `mainAxisExtent` distinto si el texto está escalado.
- Desplazamiento al inicio al cambiar búsqueda o categoría.
- `keyboardDismissBehavior: onDrag`.
- Estado vacío: “No encontramos productos con esa búsqueda.”

### 10.5 Menús contextuales

El proyecto cumple el eje del informe con varios menús:

#### Selector de sucursal

- `PopupMenuButton<Sucursal>` con `CheckedPopupMenuItem`.
- Muestra la sucursal activa y una marca de verificación.
- Deshabilitado mientras se confirma un pedido.

#### Menú contextual de producto

Se abre de tres formas:

1. Pulsación larga sobre la tarjeta (`onLongPress`).
2. Botón `...` (`Icons.more_horiz`).
3. La tarjeta completa también abre personalización al tocarla.

Opciones:

- **Personalizar** (si es bebida) o **Ver detalle**.
- **Agregar al pedido**.

Se usa `showMenu<String>` con posición calculada a partir del punto de toque (`RelativeRect.fromRect`) para que el menú aparezca cerca del dedo. Se dispara `HapticFeedback.mediumImpact()`.

#### Menú contextual de pedido del cliente

En la lista de pedidos:

- **Ver seguimiento**.
- **Repetir pedido**.

Se abre con pulsación larga o con el botón `...`. “Repetir pedido” vuelve a agregar los productos al carrito respetando los límites y luego abre el carrito.

#### Menú contextual de gestión del personal

En el panel de gestión:

- **Marcar como en preparación / listo / entregado** (según el estado actual).
- **Reenviar notificación push**.

Se abre con pulsación larga o con `...`.

#### Menú de cuenta

`PopupMenuButton<String>` en el `AppBar`:

- Muestra el correo activo.
- Muestra el rol: `Cliente` o `Personal de cafetería`.
- Opción **Cerrar sesión**.

### 10.6 Personalización de bebidas

En `_Personalizacion` (bottom sheet):

- Imagen del producto.
- Nombre y descripción.
- Selección de tamaño con `ChoiceChip`.
- Interruptor **Con hielo** / **Caliente**.
- Tipo de leche con `RadioGroup` y `RadioListTile`.
- Extras con `FilterChip`.
- Selector de cantidad (`Cantidad`), entre 1 y 20.
- Cálculo del costo total en vivo.
- Botón **Agregar · $total**.
- Cierre del bottom sheet al agregar.
- Mensaje de confirmación.

### 10.7 Carrito

Archivo: `lib/presentacion/pedidos.dart` (`CarritoView`) y `CafeteriaViewModel`.

Reglas:

- Máximo **40 líneas** distintas.
- Máximo **20 unidades** por línea.
- Fusiona líneas con la misma clave producto + opciones.
- Cantidad 0 elimina la línea.
- Total calculado en centavos.
- Pago **al retirar en barra**.
- `PopScope` impide salir mientras se confirma.
- Botón deshabilitado si el carrito está vacío o se está confirmando.
- Persistencia automática por cuenta.

### 10.8 Confirmación del pedido e idempotencia

`CafeteriaViewModel.confirmar()`:

1. Verifica que el carrito no esté vacío y que no haya otra confirmación en curso.
2. Genera una **solicitud** de 16 bytes aleatorios seguros en hexadecimal (32 caracteres) con `Random.secure()`.
3. Guarda el carrito y la solicitud antes de llamar a la API.
4. Envía `POST /api/pedidos` con:
   - `solicitud`
   - `sucursal`
   - `items`
5. El servidor calcula el ID como `sha256(uid + ':' + solicitud)`.
6. Si el pedido ya existe, devuelve **200** con el pedido existente.
7. Si es nuevo, devuelve **201**.
8. La app limpia el carrito, borra la solicitud y recarga.

Esto evita pedidos duplicados si el usuario reintenta después de un error de red o de cerrar la app.

### 10.9 Seguimiento del pedido

`SeguimientoView`:

- Muestra el estado actual y la sucursal.
- Muestra el código de retiro con espaciado amplio.
- Barra de progreso animada (`TweenAnimationBuilder`).
- Lista de los cuatro estados con iconos:
  - Completado: `check_circle`.
  - Actual: `radio_button_checked`.
  - Pendiente: `circle_outlined`.
- Detalle de líneas: cantidad × nombre y subtotal.
- Total.
- Botón de actualización manual.
- Se actualiza automáticamente por polling y por push.
- Respeta `MediaQuery.disableAnimationsOf`.

### 10.10 Bandeja de avisos

`mostrarAvisos()` abre un bottom sheet:

- Marca los avisos como vistos al abrir.
- Agrupa por `pedidoId`.
- Ordena los avisos de más reciente a más antiguo para los grupos.
- Dentro de cada grupo, ordena cronológicamente por fecha y, si empatan, por orden de estado.
- El primer grupo aparece expandido.
- Muestra título `Pedido #<código>` si el pedido está disponible.
- Muestra sucursal.
- Muestra fecha y hora con `MaterialLocalizations`.
- Enlace **Ver seguimiento**.
- Estado vacío: “Todavía no tienes avisos.”

El contador `avisosSinLeer` se calcula comparando la fecha de cada aviso con `_ultimoAvisoVisto`, persistido por UID.

### 10.11 Panel de gestión del personal

`mostrarGestion()` abre un bottom sheet al 86 % de altura:

- Título “Pedidos de la cafetería”.
- Botón de actualización.
- Filtros:
  - **Pendientes (n)**.
  - **Entregados (n)**.
  - **Todos (n)**.
- Barra de progreso mientras hay una operación.
- Mensajes de error.
- Tarjetas con:
  - Código y estado.
  - Sucursal, correo del cliente, resumen de productos y estado del envío push.
- Menú contextual para avanzar estado o reenviar.
- Etiquetas de envío:
  - `Push enviado`.
  - `Push con error`.
  - `Sin dispositivo vinculado`.
  - `Envío pendiente`.

El backend solo permite estas acciones si el UID pertenece al conjunto `personal`.

### 10.12 Cuenta y cierre de sesión

Al cerrar sesión:

1. Se espera a que terminen las escrituras pendientes del carrito.
2. Se desvincula el FID actual mediante `DELETE /api/dispositivo`.
3. Se llama a `FirebaseMessaging.instance.unregister()`.
4. Se ejecuta `FirebaseAuth.instance.signOut()`.
5. El `StreamBuilder` detecta la ausencia de usuario y regresa a `AccesoView`.

Si la desvinculación falla, se muestra un mensaje y no se fuerza el cierre silencioso.

---

## 11. Notificaciones push con Firebase Cloud Messaging

### 11.1 Arquitectura de notificaciones

```mermaid
sequenceDiagram
    participant App as App Flutter
    participant Auth as Firebase Auth
    participant API as API Express
    participant Admin as Firebase Admin
    participant FCM as FCM
    participant Device as Dispositivo

    App->>Auth: Inicia sesión
    App->>App: FirebaseMessaging.register()
    App->>API: PUT /api/dispositivo { fid }
    API->>API: Guarda hash(fid) → { fid, uid }

    Note over API: Se crea o actualiza un pedido
    API->>Admin: getMessaging().send({ token: fid, notification, data })
    Admin->>FCM: HTTP v1
    FCM->>Device: Push
    alt App en primer plano
        Device-->>App: FirebaseMessaging.onMessage
        App->>App: Notificación local (flutter_local_notifications)
    else App en segundo plano
        Device-->>App: Notificación del sistema
    else App cerrada
        Device-->>App: Notificación del sistema
        App->>App: getInitialMessage() al abrir
    end
```

### 11.2 Registro del dispositivo (FID)

El proyecto usa el flujo moderno de **installation ID** de `firebase_messaging`:

- En `AndroidManifest.xml`:
  ```xml
  <meta-data
      android:name="firebase_messaging_installation_id_enabled"
      android:value="true" />
  ```
- En el ViewModel se escucha:
  ```dart
  mensajeria.onRegistered.listen((fid) => unawaited(_registrar(fid)));
  ```
- Si no hay FID, se llama a `FirebaseMessaging.instance.register()`.
- Cuando llega un FID:
  1. Se guarda como `_fid`.
  2. Si había uno anterior distinto, se desvincula.
  3. Se vincula el nuevo con `PUT /api/dispositivo`.
  4. Se marca `_pushActivo = true`.

El backend valida el FID con la expresión regular:

```js
/^[A-Za-z0-9_-]{22}$/
```

y lo almacena bajo la clave `sha256(fid)`, lo que evita usar el identificador en claro como clave del objeto JSON. El valor almacenado conserva el FID real porque es necesario para enviar el mensaje.

### 11.3 Envío desde el backend

El envío se realiza con Firebase Admin:

```js
getMessaging().send({
  token: fid,
  notification: {
    title: aviso.titulo,
    body: aviso.cuerpo,
  },
  data: {
    pedidoId: aviso.pedidoId,
    avisoId: id,
    uid: aviso.uid,
  },
});
```

- `notification`: título y cuerpo visibles.
- `data`: datos para que la app navegue y filtre por usuario.

El envío se lanza de forma **no bloqueante** (`void intentarEnvio(...)`) para que la respuesta HTTP no espere a FCM. El estado del envío se actualiza después en el almacén.

### 11.4 Avisos por estado

En `api/app.js`:

```js
const etiquetas = {
  registrado: 'Pedido registrado',
  preparando: 'Estamos preparando tu pedido',
  listo: 'Tu pedido está listo',
  entregado: 'Pedido entregado',
};
```

Cada aviso:

- Se identifica como `<pedidoId>_<estado>`.
- Guarda `uid`, `pedidoId`, `estado`, `titulo`, `cuerpo`, `creado` y `envio`.
- Se conserva aunque el envío falle.
- Se crea al confirmar el pedido y en cada transición de estado.

### 11.5 Recepción en la app

En `CafeteriaViewModel.iniciar()` se registran:

| Escucha | Cuándo se dispara | Acción |
|---|---|---|
| `onRegistered` | Se obtiene/renueva el FID. | Vincular dispositivo. |
| `FirebaseMessaging.onMessage` | Push con la app abierta. | Mostrar notificación local, emitir en stream, recargar. |
| `FirebaseMessaging.onMessageOpenedApp` | El usuario toca una push con la app en segundo plano. | Abrir seguimiento del pedido. |
| `getInitialMessage()` | La app se abre desde una push estando cerrada. | Abrir seguimiento del pedido. |

Filtro de seguridad:

```dart
if (_cerrado || _saliendo || mensaje.data['uid'] != uid) return;
```

Esto evita mostrar notificaciones de otra cuenta en un dispositivo compartido.

### 11.6 Notificaciones locales en primer plano

`NotificacionesLocales`:

- Inicializa el plugin con `@mipmap/ic_launcher`.
- Crea el canal `miga_pedidos`.
- Nombre: “Avisos de pedidos”.
- Descripción: “Notificaciones de estado de tus pedidos en Miga Café.”
- Importancia y prioridad altas.
- `id` de notificación basado en `messageId`, `pedidoId` o la fecha.
- `payload` con el `pedidoId`.
- Al tocar la notificación local, se guarda `pedidoAbiertoDesdePush` y se navega al seguimiento.

Si el plugin falla (por ejemplo, en pruebas o entornos sin canal nativo), se captura la excepción y la app sigue funcionando.

### 11.7 Navegación desde una notificación

En `CafeteriaView`:

- Se escucha `modelo.mensajes` para mostrar un `SnackBar` cuando llega un aviso en primer plano.
- Se escucha el cambio de `pedidoAbiertoDesdePush`.
- Al detectarlo:
  1. Se vuelve a la primera ruta.
  2. Se cambia a la pestaña **Pedidos**.
  3. Se recarga el panel.
  4. Se busca el pedido por ID.
  5. Se navega a `/seguimiento` con el pedido como argumento.

### 11.8 Badge de no leídos

- `avisosSinLeer` cuenta los avisos con fecha posterior a `_ultimoAvisoVisto`.
- Si no hay marca, cuenta todos.
- Al abrir la bandeja, `marcarAvisosVistos()` guarda la fecha del aviso más reciente.
- Se muestra con `Badge.count` sobre el icono de campana.
- La marca se persiste por UID en `SharedPreferences`.

### 11.9 Estados del envío y reintentos

En cada aviso se guarda `envio`:

| Estado | Significado |
|---|---|
| `pendiente` | Aviso creado, envío aún no procesado. |
| `enviando` | Envío en curso. |
| `enviado` | Al menos un dispositivo recibió el mensaje. |
| `error` | Todos los envíos fallaron. |
| `sin_dispositivo` | El usuario no tiene dispositivos vinculados. |

Lógica de deduplicación:

- Si ya está `enviado`, no se reenvía salvo que se fuerce.
- Si está `enviando` y el último intento fue hace menos de 60 segundos, no se reenvía.
- El reenvío manual usa `forzar: true`.

Limpieza automática:

- Si FCM responde con `messaging/registration-token-not-registered` o `messaging/invalid-registration-token`, el dispositivo se elimina del almacén.
- Solo se elimina si pertenece al mismo UID del aviso.

### 11.10 Reenvío manual

`POST /api/avisos/:id/reenviar`:

- Solo personal.
- Valida el formato del ID: 64 hex + `_(registrado|preparando|listo|entregado)`.
- Verifica que el aviso exista.
- Ejecuta `intentarEnvio(id, { forzar: true })`.
- Devuelve el estado final del envío.

La app muestra un mensaje con el resultado.

---

## 12. API REST

### 12.1 Base y autenticación

- URL base local: `http://127.0.0.1:8080`.
- Emulador Android: `http://10.0.2.2:8080`.
- Prefijo de negocio: `/api`.
- Salud: `/salud` (sin autenticación).
- Todas las rutas `/api/*` requieren:
  ```http
  Authorization: Bearer <Firebase ID Token>
  ```
- El token se verifica con `getAuth().verifyIdToken(token)`.
- Si falta o es inválido: `401`.

### 12.2 Endpoints

| Método | Ruta | Rol | Descripción |
|---|---|---|---|
| `GET` | `/salud` | Público | Devuelve `{ "estado": "ok" }`. |
| `GET` | `/api/panel` | Cliente / Personal | Pedidos y avisos propios (máx. 60), y flag `personal`. |
| `GET` | `/api/gestion` | Personal | Últimos 100 pedidos con `ultimoAvisoId` y `ultimoEnvio`. |
| `POST` | `/api/pedidos` | Cliente / Personal | Crea un pedido de forma idempotente. |
| `PATCH` | `/api/pedidos/:id/estado` | Personal | Avanza el estado al siguiente permitido. |
| `POST` | `/api/avisos/:id/reenviar` | Personal | Reenvía un aviso push. |
| `PUT` | `/api/dispositivo` | Cliente / Personal | Vincula un FID al UID. |
| `DELETE` | `/api/dispositivo` | Cliente / Personal | Desvincula un FID del UID. |

### 12.3 `GET /salud`

Respuesta:

```json
{ "estado": "ok" }
```

Usado por `ejecutar-celular.ps1` antes de lanzar la app.

### 12.4 `GET /api/panel`

Respuesta:

```json
{
  "pedidos": [
    {
      "id": "933757db80fdc3c507967198289697308985362e70bbf075e6a4a97e47b112c9",
      "codigo": "5370",
      "sucursal": "centro",
      "nombreSucursal": "Local Centro",
      "items": [
        {
          "producto": "flat-white",
          "nombre": "Flat White",
          "cantidad": 2,
          "unitario": 350,
          "opciones": {
            "tamano": "Chico",
            "leche": "Entera",
            "temperatura": "Caliente",
            "extras": []
          }
        }
      ],
      "total": 700,
      "uid": "uCtf5CM0J1WhG3rmDufxRpGN8cx2",
      "clienteCorreo": "cliente@ejemplo.com",
      "creado": "2026-12-07T01:46:42.605Z",
      "estado": "preparando",
      "pago": "al_retirar"
    }
  ],
  "avisos": [
    {
      "id": "933757db..._registrado",
      "uid": "uCtf5CM0J1WhG3rmDufxRpGN8cx2",
      "pedidoId": "933757db...",
      "estado": "registrado",
      "titulo": "Pedido registrado",
      "cuerpo": "Pedido #5370 · Local Centro",
      "creado": "2026-12-07T01:46:42.606Z",
      "envio": "enviado",
      "ultimoIntento": 1796608002610
    }
  ],
  "personal": false
}
```

Solo se devuelven pedidos y avisos cuyo `uid` coincide con el token. Se ordenan por fecha descendente y se limitan a 60.

### 12.5 `GET /api/gestion`

Solo personal. Devuelve hasta 100 pedidos de todos los clientes, enriquecidos con:

- `ultimoAvisoId`: ID del aviso correspondiente al estado actual, o vacío.
- `ultimoEnvio`: estado del envío de ese aviso, o vacío.

### 12.6 `POST /api/pedidos`

Cuerpo:

```json
{
  "solicitud": "0123456789abcdef0123456789abcdef",
  "sucursal": "centro",
  "items": [
    {
      "producto": "latte",
      "cantidad": 2,
      "opciones": {
        "tamano": "Mediano",
        "leche": "Avena",
        "temperatura": "Caliente",
        "extras": ["Shot extra"]
      }
    }
  ]
}
```

Validaciones:

- `solicitud`: string de 32 caracteres hexadecimales.
- `sucursal`: debe existir en el catálogo.
- `items`: entre 1 y 40 líneas.
- `producto`: debe existir.
- `cantidad`: entero entre 1 y 20.
- Si es bebida:
  - `tamano` debe existir.
  - `leche` debe existir.
  - `temperatura` debe ser `Caliente` o `Con hielo`.
  - `extras` debe ser arreglo, máximo 3, sin duplicados y con claves válidas.
- El servidor ignora `unitario` enviado por el cliente y **recalcula** el precio.

Respuesta nueva: `201`.

```json
{
  "pedido": {
    "sucursal": "centro",
    "nombreSucursal": "Local Centro",
    "items": [
      {
        "producto": "latte",
        "nombre": "Latte de la casa",
        "cantidad": 2,
        "unitario": 500,
        "opciones": {
          "tamano": "Mediano",
          "leche": "Avena",
          "temperatura": "Caliente",
          "extras": ["Shot extra"]
        }
      }
    ],
    "total": 1000,
    "id": "<sha256>",
    "uid": "<uid>",
    "clienteCorreo": "cliente@ejemplo.com",
    "creado": "2026-12-07T01:46:42.605Z",
    "estado": "registrado",
    "codigo": "5370",
    "pago": "al_retirar"
  }
}
```

Respuesta repetida: `200` con el mismo pedido.

### 12.7 `PATCH /api/pedidos/:id/estado`

Cuerpo:

```json
{ "estado": "preparando" }
```

Reglas:

- Solo personal.
- `id` debe ser 64 hex.
- `estado` debe ser uno de los cuatro.
- Solo se permite avanzar al **siguiente** estado:
  - `registrado → preparando`
  - `preparando → listo`
  - `listo → entregado`
- Cualquier salto inválido devuelve `409`.
- Si el pedido no existe, `404`.
- Si el estado enviado es igual al actual, no se duplica el aviso.

Respuesta:

```json
{ "pedido": { "...": "..." } }
```

### 12.8 `PUT /api/dispositivo`

Cuerpo:

```json
{ "fid": "dvZRJJVWRHK6ypeb5lEV4n" }
```

- Valida el FID con `^[A-Za-z0-9_-]{22}$`.
- Guarda `hash(fid) → { fid, uid }`.
- Responde `204`.

### 12.9 `DELETE /api/dispositivo`

Cuerpo:

```json
{ "fid": "dvZRJJVWRHK6ypeb5lEV4n" }
```

- Solo elimina si el dispositivo pertenece al mismo UID.
- Responde `204`.

### 12.10 `POST /api/avisos/:id/reenviar`

- Solo personal.
- ID con formato `<pedidoId>_<estado>`.
- Fuerza el envío.
- Responde `{ "envio": "enviado" | "error" | "sin_dispositivo" | ... }`.

### 12.11 Manejo de errores

Formato general:

```json
{ "error": "Mensaje legible." }
```

Códigos usados:

| Código | Situación |
|---|---|
| `400` | Datos inválidos, JSON malformado. |
| `401` | Falta token, token inválido o expirado. |
| `403` | Acción exclusiva de personal. |
| `404` | Pedido, aviso o ruta no encontrada. |
| `409` | Transición de estado inválida. |
| `413` | Cuerpo mayor a 32 KB. |
| `500` | Error interno no controlado. |

El middleware final captura:

- `ErrorApi` con su estado.
- `entity.parse.failed` → JSON inválido.
- `413` → solicitud demasiado grande.
- Otros → 500 con mensaje genérico.

Además, `app.disable('x-powered-by')` oculta la cabecera de Express.

---

## 13. Persistencia de datos

### 13.1 Persistencia local en Flutter

`CarritoLocal` usa `SharedPreferences`.

Claves:

| Clave | Contenido |
|---|---|
| `miga.carrito.v1.<uid>` | Borrador del carrito: sucursal, líneas y solicitud. |
| `miga.avisos_vistos.v1.<uid>` | Fecha ISO del último aviso visto. |
| `miga.permiso_notificaciones_consultado` | Booleano global de permiso consultado. |

Características:

- **Aislamiento por cuenta**: cada UID tiene su propio carrito y marca de avisos.
- **Validación al restaurar**:
  - Máximo 40 líneas.
  - Cantidades entre 1 y 20.
  - Producto existente.
  - Opciones válidas para bebidas.
  - Extras sin duplicados.
  - Solicitud de 32 hex solo si el pedido restaurado es consistente.
- **Escritura serializada** con `_pendiente` para evitar condiciones de carrera.
- **Tolerancia a errores**: si el JSON es inválido o hay un `TypeError`, se descarta el borrador.
- **`esperarEscrituras()`** se usa al cerrar sesión para no perder datos.

### 13.2 Persistencia del servidor

`Almacen` en `api/almacen.js`.

- Archivo por defecto: `api/datos/cafeteria.json`.
- Se puede cambiar con `CAFETERIA_DATOS`.
- Estructura:

```json
{
  "pedidos": {},
  "avisos": {},
  "dispositivos": {}
}
```

- Si el archivo no existe, devuelve la estructura vacía.
- Las operaciones se **serializan** con una promesa encadenada.
- `editar()`:
  1. Lee el archivo.
  2. Aplica la función de cambio.
  3. Crea el directorio si no existe.
  4. Escribe un archivo temporal con modo `0600`.
  5. Renombra el temporal al archivo final (operación atómica).
  6. Reintenta hasta 5 veces si aparecen `EPERM`, `EBUSY` o `EACCES`.
- Esto evita corrupción por escrituras concurrentes o bloqueos de Windows.

### 13.3 Datos de ejemplo

El archivo actual contiene pedidos de prueba, avisos en los cuatro estados y un dispositivo vinculado. Está excluido de Git mediante `/api/datos/`.

---

## 14. Seguridad

### 14.1 Autenticación y autorización

- Firebase Authentication emite ID tokens JWT.
- La app los obtiene con `usuario.getIdToken()` en cada solicitud.
- El backend los verifica con Firebase Admin.
- El UID se obtiene del token, **no** del cuerpo de la solicitud.
- El rol de personal se determina en el servidor comparando el UID con `CAFETERIA_PERSONAL_UIDS`.
- Las rutas sensibles usan el middleware `exigirPersonal`.

### 14.2 Validación y confianza del cliente

- El servidor **no confía** en precios, nombres ni totales enviados por el cliente.
- Recalcula cada línea con el catálogo oficial.
- Valida productos, cantidades, tamaños, leches, temperaturas y extras.
- Limita el tamaño del cuerpo a 32 KB.
- Valida formatos de IDs y FIDs con expresiones regulares.

### 14.3 Idempotencia

- La solicitud del pedido es un nonce de 32 hex generado con `Random.secure()`.
- El ID del pedido es `sha256(uid + ':' + solicitud)`.
- Un reintento con la misma solicitud devuelve el pedido existente.
- Esto protege contra duplicados por reintentos de red.

### 14.4 Protección de credenciales

- La cuenta de servicio de Firebase se entrega por `GOOGLE_APPLICATION_CREDENTIALS`.
- `.gitignore` excluye:
  - `/api/.env`
  - `/api/datos/`
  - `*service-account*.json`
  - `*firebase-adminsdk*.json`
- `iniciar.js` valida que el JSON sea de tipo `service_account`, del proyecto correcto y con `private_key` y `client_email`.
- El archivo `ejecucion-local.json` se escribe con permisos `0600`.
- Las API keys de Firebase en `firebase_options.dart` y `google-services.json` son identificadores públicos del cliente, no secretos de servidor; aun así, deben restringirse en la consola de Firebase.

### 14.5 Seguridad en la comunicación

- En modo `release`, `CafeteriaApi` exige una URL `https://`.
- En modo debug permite HTTP solo para desarrollo local.
- Las credenciales de FCM viajan por la API HTTP v1 de Firebase.
- El servidor escucha por defecto en `127.0.0.1`; para producción debe configurarse `HOST` y un proxy HTTPS.

### 14.6 Privacidad

- Cada usuario solo ve sus propios pedidos y avisos en `/api/panel`.
- Las notificaciones incluyen `uid` en `data` y la app descarta los mensajes de otra cuenta.
- El correo del cliente solo se expone en `/api/gestion`, accesible únicamente al personal.
- Los FID se almacenan con clave hash.

### 14.7 Otras medidas

- `x-powered-by` deshabilitado.
- Errores internos no se filtran al cliente.
- Tokens FCM inválidos se eliminan automáticamente.
- Se evita registrar información sensible en logs; solo se registra el código de error FCM.
- El cierre de sesión desvincula el dispositivo.

---

## 15. Configuración y ejecución del proyecto

### 15.1 Requisitos previos

- Flutter instalado y en `PATH`.
- Dart (incluido con Flutter).
- Node.js 22 o superior.
- npm.
- Android Studio o emulador Android.
- Cuenta y proyecto Firebase.
- Para dispositivo físico: adb y depuración USB.
- Para Windows: PowerShell.

### 15.2 Configuración de Firebase

1. Mantener `lib/firebase_options.dart` y `android/app/google-services.json` del proyecto `appnotificaciones-caca5`.
2. En **Firebase Console → Authentication**, habilitar **Correo electrónico/contraseña**.
3. Crear una cuenta cliente y otra de personal.
4. Copiar el **UID** del personal desde *Authentication → Usuarios*.
5. Habilitar **Firebase Cloud Messaging API (HTTP v1)**.
6. Descargar la clave de cuenta de servicio y guardarla **fuera del repositorio**.
7. En Android 13+, aceptar el permiso de notificaciones al abrir la app.

### 15.3 Variables de entorno del backend

| Variable | Obligatoria | Descripción |
|---|---|---|
| `FIREBASE_PROJECT_ID` | Sí | ID del proyecto Firebase. |
| `GOOGLE_APPLICATION_CREDENTIALS` | Sí | Ruta al JSON de cuenta de servicio. |
| `CAFETERIA_PERSONAL_UIDS` | No | Lista de UIDs de personal separados por coma. |
| `PORT` | No | Puerto, por defecto `8080`. |
| `HOST` | No | Host de escucha, por defecto `127.0.0.1`. |
| `CAFETERIA_DATOS` | No | Ruta alternativa del archivo JSON de datos. |

### 15.4 Iniciar la API (Terminal 1)

Opción rápida:

```powershell
cd api
npm ci
npm run iniciar
```

`npm run iniciar`:

- Busca la cuenta de servicio en `GOOGLE_APPLICATION_CREDENTIALS` o en `~/Downloads/miga-firebase.json`.
- Valida el JSON.
- Lee o pregunta el UID del personal.
- Guarda el UID en `api/datos/ejecucion-local.json`.
- Define las variables de entorno y arranca `servidor.js`.

Opción manual:

```powershell
cd api
$env:FIREBASE_PROJECT_ID = 'appnotificaciones-caca5'
$env:GOOGLE_APPLICATION_CREDENTIALS = 'C:\ruta\privada\cuenta-servicio.json'
$env:CAFETERIA_PERSONAL_UIDS = 'UID_DE_LA_CUENTA_DEL_PERSONAL'
npm start
```

Verificación:

```powershell
Invoke-RestMethod http://127.0.0.1:8080/salud
# { estado: ok }
```

### 15.5 Ejecutar la app Flutter (Terminal 2)

#### Opción A: emulador Android

```powershell
flutter pub get
flutter emulators --launch Flutter_API_36
flutter devices
flutter run -d emulator-5554
```

En debug, la app apunta automáticamente a `http://10.0.2.2:8080` (dirección del host desde el emulador).

#### Opción B: celular Android físico por USB

1. Activar **Opciones de desarrollador → Depuración USB**.
2. Conectar y aceptar el aviso de confianza.
3. Con la API encendida:

```powershell
.\ejecutar-celular.ps1
```

El script:

- Verifica que `/salud` responda.
- Detecta el dispositivo con `adb devices`.
- Ejecuta `adb reverse tcp:8080 tcp:8080`.
- Lanza `flutter run` con `--dart-define=API_URL=http://127.0.0.1:8080`.

**Importante**: si la API corre solo en la PC, el celular debe seguir conectado por USB para alcanzarla.

#### Opción C: APK independiente

1. Desplegar `api/` en un servidor Node.js con HTTPS (Render, Railway, etc.) configurando las variables de entorno.
2. Compilar:

```powershell
flutter build apk --release --dart-define=API_URL=https://tu-servidor-api.com
```

3. Copiar `build/app/outputs/flutter-apk/app-release.apk` al celular e instalarlo.

En `--release` la app exige HTTPS.

### 15.6 URL de la API en Flutter

`CafeteriaApi._base`:

- Si `API_URL` está definido:
  - Debe ser una URI válida con autoridad.
  - Debe ser `https://`; en debug también se acepta `http://`.
  - Se eliminan barras finales.
- Si no está definido:
  - En release lanza error.
  - En debug y Android usa `http://10.0.2.2:8080`.
  - En otros entornos usa `http://127.0.0.1:8080`.

### 15.7 Limpieza

```powershell
flutter clean
```

Elimina artefactos temporales de compilación. Si se desea conservar un APK, copiarlo fuera de `build/` antes.

---

## 16. Pruebas automatizadas

### 16.1 Pruebas de Flutter

Comando:

```powershell
flutter analyze
flutter test
```

#### `test/widget_test.dart`

Cubre:

1. **Carta responsiva** en `375x812` y `812x375`:
   - Se renderiza sin excepciones.
   - Permite agregar Flat White.
   - Verifica cantidad y total.
2. **Campana de avisos**:
   - Agrupa por pedido.
   - Ordena los estados cronológicamente.
   - Muestra el grupo correcto.
   - Marca los avisos como vistos.
3. **Menú contextual por pulsación larga**:
   - Aparecen “Personalizar” y “Agregar al pedido”.
   - Agregar incrementa la cantidad.
4. **Diálogo de recuperación de contraseña**:
   - El botón existe.
   - Abre el diálogo “Recuperar contraseña”.

#### `test/carrito_local_test.dart`

Cubre:

- Restauración del carrito por cuenta.
- Aislamiento entre UIDs.
- Conservación de sucursal, cantidades y extras.
- Cálculo del total.
- Reutilización de la solicitud tras un fallo de red.
- Limpieza del carrito al confirmar.
- Persistencia de la sucursal después de confirmar.

Usa:

- `SharedPreferences.setMockInitialValues({})`.
- `MockClient` de `package:http/testing.dart`.
- Un catálogo real cargado desde `assets/catalogo.json`.

### 16.2 Pruebas del backend

Comando:

```powershell
npm --prefix api test
# o
cd api
npm test
```

#### `api/pedidos.test.js`

Cubre:

- Recálculo de precio con extras y cantidad.
- Rechazo de cantidades inválidas.
- Rechazo de extras duplicados.
- Transiciones válidas de estado.
- Rechazo de saltos inválidos.

#### `api/app.test.js`

Cubre el flujo completo con un servidor real en puerto efímero:

- Token inválido → `401`.
- Vinculación de dispositivo → `204`.
- Creación de pedido → `201`.
- Total calculado en servidor.
- Correo del cliente.
- Idempotencia → `200` con el mismo ID.
- Aislamiento entre usuarios en `/panel`.
- Cliente no puede cambiar estado → `403`.
- Salto inválido → `409`.
- Avance por los cuatro estados.
- Cuatro avisos enviados al FID.
- Payload con `pedidoId`.
- Gestión con correo, último aviso y último envío.
- Reenvío manual.
- Persistencia en disco.
- Eliminación automática de tokens FCM inválidos.

### 16.3 Cobertura conceptual

| Área | Cubierta por |
|---|---|
| Dominio de pedidos | `pedidos.test.js` |
| API REST y roles | `app.test.js` |
| Persistencia y concurrencia | `app.test.js` + `Almacen` |
| Carrito local e idempotencia | `carrito_local_test.dart` |
| UI responsiva y menús | `widget_test.dart` |
| Avisos y badge | `widget_test.dart` |

---

## 17. Interfaz, tema visual, accesibilidad e internacionalización

### 17.1 Tema visual

`lib/presentacion/tema.dart` define una paleta oscura tipo cafetería:

| Constante | Color | Uso |
|---|---|---|
| `Miga.fondo` | `#181411` | Fondo general. |
| `Miga.superficie` | `#221C18` | Tarjetas y campos. |
| `Miga.relieve` | `#302620` | Superficies elevadas. |
| `Miga.acento` | `#E1B982` | Color principal (dorado café). |
| `Miga.texto` | `#F6EDE4` | Texto principal. |
| `Miga.secundario` | `#C3B0A1` | Texto secundario. |
| `Miga.borde` | `#624E42` | Bordes. |

- `useMaterial3: true`.
- Fuente base `Inter`.
- Títulos con `Fraunces`.
- `ColorScheme.fromSeed` en modo oscuro.
- `AppBar` sin elevación.
- Campos de texto rellenos y bordeados.
- `NavigationBar` de 64 px.
- Botones redondeados de 12 px.
- Componentes reutilizables:
  - `FotoProducto`: imagen con *fallback* a icono.
  - `Panel`: tarjeta con borde y radio.
  - `Precio`: texto con cifras tabulares.
  - `mensaje`: helper de `SnackBar`.

### 17.2 Responsividad

- `ConstrainedBox` con anchos máximos:
  - Login: 460.
  - Contenido principal: 760.
  - Carrito y seguimiento: 660.
- Carta con 1, 2 o 3 columnas según ancho y escala de texto.
- `Wrap` para botones y chips.
- `SafeArea` en pantallas y hojas.
- `FractionallySizedBox` para bottom sheets.
- `LayoutBuilder` y `MediaQuery` para adaptar.

### 17.3 Accesibilidad

- Tooltips en iconos y botones.
- `Semantics` con `liveRegion` para errores de autenticación.
- `Semantics` en tarjetas de producto.
- `semanticsLabel` en la barra de progreso.
- `excludeFromSemantics` en imágenes decorativas.
- Haptics en acciones importantes.
- Respeto a `MediaQuery.disableAnimationsOf`.
- Texto escalable: la carta cambia a una columna si la escala es grande.
- Contraste alto por el tema oscuro.

### 17.4 Internacionalización

- `locale: const Locale('es', 'EC')`.
- `supportedLocales: const [Locale('es', 'EC')]`.
- `GlobalMaterialLocalizations.delegates`.
- Fechas y horas formateadas con `MaterialLocalizations`.
- Textos de la interfaz en español.

### 17.5 Experiencia de usuario

- Badge de avisos no leídos.
- Pull to refresh en pedidos.
- Polling silencioso cada 18 segundos.
- Actualización al volver del segundo plano.
- SnackBars para confirmaciones y errores.
- Indicadores de carga.
- Estados vacíos claros.
- Confirmación de pedido con bloqueo de navegación.
- Código de retiro grande y legible.
- Seguimiento visual con progreso.
- Menús contextuales con posición cercana al toque.

---

## 18. Rendimiento, robustez y decisiones de diseño

### 18.1 Rendimiento

- **Catálogo local**: evita una llamada de red para mostrar la carta.
- **Polling de 18 s solo en primer plano**: reduce consumo en segundo plano.
- **Refresco silencioso**: no muestra spinner en cada actualización.
- **Límites de datos**: 60 pedidos/avisos en panel y 100 en gestión.
- **Envío FCM no bloqueante**: la respuesta HTTP no espera a Firebase.
- **Escritura serializada**: evita bloqueos y corrupción.
- **IndexedStack**: conserva el estado de las pestañas sin reconstruirlas.
- **Listas perezosas**: `ListView`/`GridView.builder` para catálogo y pedidos.

### 18.2 Robustez

- Manejo de errores de red con mensajes claros.
- Reintentos de escritura en Windows.
- Validación de datos restaurados de `SharedPreferences`.
- Idempotencia de pedidos.
- Limpieza de tokens FCM inválidos.
- Filtro de notificaciones por UID.
- Cancelación de timers y suscripciones en `dispose()`.
- `PopScope` durante la confirmación.
- Fallback visual si falla la carga de imágenes.
- Pantalla de error si falla Firebase al arrancar.
- Captura de excepciones en notificaciones locales.

### 18.3 Decisiones de diseño justificadas

| Decisión | Justificación |
|---|---|
| Provider + ChangeNotifier | Estado compartido y reactivo con bajo acoplamiento. |
| Un ViewModel por UID | Evita fugas de datos entre cuentas. |
| Precios en centavos | Evita errores de punto flotante. |
| Recálculo en servidor | Seguridad e integridad del negocio. |
| Idempotencia con nonce | Evita pedidos duplicados por reintentos. |
| JSON transaccional | Simplicidad de despliegue sin base de datos. |
| FCM + notificaciones locales | Cubre primer plano, segundo plano y app cerrada. |
| Roles en servidor | La UI no es una frontera de seguridad. |
| Rutas nombradas | Navegación desacoplada y deep links internos. |
| Tema oscuro con fuentes locales | Identidad visual consistente y sin dependencia de red. |

---

## 19. Limitaciones y posibles mejoras

### 19.1 Limitaciones actuales

- **Persistencia JSON**: adecuada para un proyecto académico, pero no para alta concurrencia o múltiples instancias.
- **Sin base de datos real**: no hay índices, consultas ni transacciones distribuidas.
- **Sin paginación**: el panel limita a 60 y gestión a 100, pero no hay “cargar más”.
- **Sin CORS configurado**: la app móvil no lo necesita, pero un cliente web podría fallar.
- **Sin web push**: la configuración de FCM está orientada a Android/iOS.
- **Linux no soportado por `firebase_options.dart`**: lanza `UnsupportedError`.
- **Pago simulado**: siempre `al_retirar`; no hay pasarela de pago.
- **Sin eliminación de cuenta** ni gestión de perfiles.
- **Sin refresh token explícito en el cliente**: Firebase SDK renueva la sesión, pero no hay lógica propia de reintento por `401`.
- **Sin CI/CD**: las pruebas se ejecutan manualmente.
- **Sin observabilidad**: solo logs de error.
- **Sin rate limiting**: la API no limita intentos por IP/usuario.
- **Sin tests de integración con Firebase real**: las pruebas usan dobles.
- **Dependencia de permisos del usuario**: si rechaza notificaciones, no recibirá push.
- **Sin soporte offline para pedidos**: el catálogo y carrito son locales, pero confirmar requiere red.

### 19.2 Mejoras propuestas

1. Migrar la persistencia a **PostgreSQL**, **Firestore** o **SQLite** con un ORM.
2. Añadir **paginación** y filtros por fecha/estado.
3. Implementar **CORS** y *rate limiting*.
4. Añadir **CI/CD** con GitHub Actions para `flutter test`, `flutter analyze` y `npm test`.
5. Incorporar **manejo de refresh token** y reintento automático en `401`.
6. Añadir **notificaciones web** y configuración completa para iOS.
7. Implementar **pagos** y estados de pago.
8. Añadir **panel administrativo web**.
9. Incorporar **métricas** y **tracing**.
10. Añadir **pruebas de integración** con el emulador de Firebase.
11. Implementar **borrado de cuenta** y políticas de privacidad.
12. Añadir **soporte multi-sucursal** con inventario y disponibilidad.
13. Implementar **notificaciones programadas** o recordatorios.
14. Añadir **accesibilidad** con pruebas automáticas.
15. Internacionalizar a otros idiomas.

---

## 20. Glosario de términos

| Término | Definición |
|---|---|
| **API REST** | Interfaz HTTP con recursos y métodos (GET, POST, PUT, PATCH, DELETE). |
| **FCM** | Firebase Cloud Messaging, servicio de notificaciones push de Firebase. |
| **FID** | Identificador de instalación de Firebase Messaging. |
| **JWT** | JSON Web Token; token firmado que identifica al usuario. |
| **UID** | Identificador único del usuario en Firebase Authentication. |
| **Provider** | Paquete de Flutter para inyección y gestión de estado. |
| **ChangeNotifier** | Clase de Flutter que notifica cambios a sus oyentes. |
| **ViewModel** | Objeto que expone estado y acciones para la vista. |
| **Idempotencia** | Propiedad por la cual repetir una operación no cambia el resultado. |
| **Nonce** | Valor aleatorio de un solo uso. |
| **Hash SHA-256** | Función criptográfica que produce una huella de 64 hex. |
| **Aviso** | Registro de una notificación enviada o pendiente. |
| **FID hash** | Clave derivada del FID para almacenarlo sin exponerlo como clave. |
| **Bottom sheet** | Hoja modal que sube desde la parte inferior. |
| **SnackBar** | Mensaje breve en la parte inferior de la pantalla. |
| **Semantics** | Árbol de accesibilidad de Flutter. |
| **Material 3** | Sistema de diseño de Google. |
| **Deep link** | Navegación directa a una pantalla específica. |
| **Service account** | Cuenta de servicio de Google con credenciales privadas. |
| **BoM** | *Bill of Materials*; gestiona versiones de dependencias. |

---

## 21. Apéndice A: descripción archivo por archivo

### 21.1 Raíz

| Archivo | Descripción |
|---|---|
| `pubspec.yaml` | Metadatos, SDK, dependencias, assets y fuentes. |
| `pubspec.lock` | Versiones exactas resueltas. |
| `analysis_options.yaml` | Lints de Flutter y exclusiones del analizador. |
| `README.md` | Guía funcional, configuración, ejecución y créditos. |
| `firebase.json` | Configuración de FlutterFire por plataforma. |
| `ejecutar-celular.ps1` | Script de ejecución en dispositivo físico. |
| `Informe 2 Menus.docx` | Enunciado académico. |
| `.gitignore` | Exclusión de artefactos, datos y secretos. |
| `.metadata` | Metadatos de Flutter. |

### 21.2 `lib/`

| Archivo | Descripción |
|---|---|
| `main.dart` | Arranque, Firebase, catálogo, sesión, provider y rutas. |
| `rutas.dart` | Constantes de rutas. |
| `firebase_options.dart` | Opciones de Firebase. |
| `dominio/modelos.dart` | Modelos y reglas de dominio. |
| `datos/cafeteria_api.dart` | Cliente HTTP autenticado. |
| `datos/carrito_local.dart` | Persistencia local por UID. |
| `datos/notificaciones_locales.dart` | Notificaciones locales Android. |
| `presentacion/cafeteria_viewmodel.dart` | Estado y lógica de la app. |
| `presentacion/entrada.dart` | Login, registro, shell principal y cuenta. |
| `presentacion/carta.dart` | Catálogo, menús y personalización. |
| `presentacion/pedidos.dart` | Carrito, pedidos, seguimiento, avisos y gestión. |
| `presentacion/tema.dart` | Tema, componentes y helpers. |

### 21.3 `api/`

| Archivo | Descripción |
|---|---|
| `package.json` | Dependencias y scripts. |
| `servidor.js` | Entrada de producción. |
| `iniciar.js` | Entrada de desarrollo con cuenta de servicio. |
| `app.js` | Rutas, middleware, avisos y FCM. |
| `pedidos.js` | Validación y cálculo de pedidos. |
| `almacen.js` | Persistencia JSON transaccional. |
| `app.test.js` | Pruebas de integración. |
| `pedidos.test.js` | Pruebas unitarias. |
| `datos/cafeteria.json` | Datos locales (no versionado). |
| `datos/ejecucion-local.json` | UID de personal (no versionado). |

### 21.4 `test/`

| Archivo | Descripción |
|---|---|
| `widget_test.dart` | Pruebas de interfaz. |
| `carrito_local_test.dart` | Pruebas de persistencia e idempotencia. |

### 21.5 `assets/`

| Archivo | Descripción |
|---|---|
| `catalogo.json` | Productos, sucursales y personalización. |
| `fotos/*.jpg` | Imágenes de productos y fondo. |
| `fuentes/Fraunces.ttf` | Tipografía de títulos. |
| `fuentes/Inter.ttf` | Tipografía de texto. |
| `fuentes/*-LICENSE.txt` | Licencias OFL. |

### 21.6 `android/`

| Archivo | Descripción |
|---|---|
| `app/build.gradle.kts` | Configuración Android, Firebase BoM, Java 17, minSdk 24. |
| `app/google-services.json` | Configuración del proyecto Firebase. |
| `app/src/main/AndroidManifest.xml` | Permisos y metadatos de FCM. |
| `app/src/main/kotlin/.../MainActivity.kt` | Actividad Flutter. |
| `settings.gradle.kts` | Plugins y repositorios. |
| `build.gradle.kts` | Configuración raíz y corrección de repositorios. |

### 21.7 Otras plataformas

- `ios/`, `macos/`, `linux/`, `windows/`, `web/`: andamiaje generado por Flutter. La configuración de Firebase está presente para Android, iOS, macOS, web y Windows; Linux no está configurado.
- `macos/RunnerTests/`, `ios/RunnerTests/`: pruebas nativas vacías generadas por Flutter.
- `web/manifest.json`, `web/index.html`: metadatos web.

---

## 22. Apéndice B: comandos rápidos

### 22.1 Flutter

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d emulator-5554
flutter build apk --release --dart-define=API_URL=https://tu-servidor-api.com
flutter clean
```

### 22.2 Backend

```bash
cd api
npm ci
npm run iniciar
npm start
npm test
```

### 22.3 Verificación de la API

```bash
curl http://127.0.0.1:8080/salud
# {"estado":"ok"}
```

### 22.4 Dispositivo físico

```powershell
adb devices
adb reverse tcp:8080 tcp:8080
.\ejecutar-celular.ps1
```

### 22.5 Variables de entorno

```powershell
$env:FIREBASE_PROJECT_ID = 'appnotificaciones-caca5'
$env:GOOGLE_APPLICATION_CREDENTIALS = 'C:\ruta\privada\cuenta-servicio.json'
$env:CAFETERIA_PERSONAL_UIDS = 'UID_DEL_PERSONAL'
$env:PORT = '8080'
$env:HOST = '127.0.0.1'
$env:CAFETERIA_DATOS = 'C:\ruta\alternativa\cafeteria.json'
```

### 22.6 Ejemplo de solicitud autenticada

```bash
curl -X GET http://127.0.0.1:8080/api/panel \
  -H "Authorization: Bearer <ID_TOKEN>"
```

---

## 23. Diagramas sencillos (PlantUML)

Esta sección incluye diagramas **simples** en PlantUML para visualizar la estructura y el comportamiento principal del proyecto.

### 23.1 Arquitectura general

```plantuml
@startuml
actor "Cliente / Personal" as U

rectangle "App Flutter\nMiga Café" as APP
rectangle "API REST\nNode.js + Express" as API
database "cafeteria.json" as DB

cloud "Firebase" {
  rectangle "Authentication" as AUTH
  rectangle "Cloud Messaging\n(FCM)" as FCM
}

U --> APP : usa la app
APP --> AUTH : inicio de sesión
APP --> API : solicitudes REST\n+ token JWT
API --> AUTH : verifica token
API --> DB : lee / guarda datos
API --> FCM : envía notificación
FCM --> APP : push al dispositivo
@enduml
```

### 23.2 Casos de uso

```plantuml
@startuml
left to right direction

actor Cliente
actor Personal

rectangle "Miga Café" {
  usecase "Iniciar sesión" as UC1
  usecase "Ver catálogo" as UC2
  usecase "Personalizar y agregar\nproducto" as UC3
  usecase "Confirmar pedido" as UC4
  usecase "Ver seguimiento" as UC5
  usecase "Ver avisos" as UC6
  usecase "Gestionar pedidos" as UC7
  usecase "Cambiar estado" as UC8
  usecase "Reenviar notificación" as UC9
}

Cliente --> UC1
Cliente --> UC2
Cliente --> UC3
Cliente --> UC4
Cliente --> UC5
Cliente --> UC6

Personal --> UC1
Personal --> UC7
UC7 ..> UC8 : incluye
UC7 ..> UC9 : incluye
@enduml
```

### 23.3 Secuencia: confirmar pedido y enviar notificación

```plantuml
@startuml
actor Cliente
participant "App Flutter" as App
participant "API REST" as API
database "cafeteria.json" as DB
participant "Firebase Admin\n/ FCM" as FCM

Cliente -> App: Confirmar pedido
App -> API: POST /api/pedidos\n(JWT + solicitud + items)
API -> API: Validar datos\ny recalcular precio
API -> DB: Guardar pedido\ny aviso "registrado"
API --> App: 201 Pedido creado
API -> FCM: Enviar push
FCM --> App: Notificación al dispositivo
App --> Cliente: Muestra seguimiento\ny aviso
@enduml
```

### 23.4 Estados del pedido

```plantuml
@startuml
[*] --> Registrado : cliente confirma pedido

Registrado --> EnPreparacion : personal avanza
EnPreparacion --> Listo : personal avanza
Listo --> Entregado : personal avanza

Entregado --> [*]

note right of Registrado : push: Pedido registrado
note right of EnPreparacion : push: En preparación
note right of Listo : push: Pedido listo
note right of Entregado : push: Pedido entregado
@enduml
```

### 23.5 Modelo de dominio simplificado

```plantuml
@startuml
class Catalogo {
  productos
  sucursales
  tamanos
  leches
  extras
}

class Producto {
  id
  nombre
  precio
  categoria
  bebida
}

class Sucursal {
  id
  nombre
  minutos
}

class Pedido {
  id
  codigo
  estado
  total
  creado
}

class LineaPedido {
  cantidad
  opciones
}

class Aviso {
  pedidoId
  titulo
  estado
  creado
}

Catalogo "1" o-- "*" Producto
Catalogo "1" o-- "*" Sucursal
Pedido "1" o-- "*" LineaPedido
LineaPedido "*" --> "1" Producto
Pedido "1" -- "*" Aviso
Pedido "*" --> "1" Sucursal : se recoge en
@enduml
```

---

## 24. Conclusiones

Miga Café es un proyecto completo que integra los temas centrales de la asignatura:

- **Desarrollo móvil con Flutter** y una interfaz Material 3 consistente, responsiva y accesible.
- **Menús contextuales** implementados en productos, pedidos, sucursales, gestión y cuenta.
- **Autenticación** con Firebase Authentication y roles diferenciados.
- **API REST** con Node.js/Express, validación, autorización, idempotencia y persistencia.
- **Notificaciones push** con Firebase Cloud Messaging en los cuatro estados del pedido, incluyendo primer plano, segundo plano y apertura desde notificación.
- **Notificaciones locales** para garantizar visibilidad en Android.
- **Persistencia local** por cuenta y **persistencia del servidor** con escritura atómica.
- **Seguridad** basada en tokens, validación del servidor, recálculo de precios y protección de credenciales.
- **Pruebas automatizadas** de UI, persistencia, dominio y API.

La arquitectura elegida —capas, MVVM en el cliente, Provider para el estado, Express para el backend y Firebase para identidad y mensajería— mantiene un equilibrio adecuado entre simplicidad, claridad y funcionalidad. El proyecto cumple los requerimientos del Informe 2.1 y deja una base sólida para evolucionar hacia una solución de producción con base de datos, CI/CD, pagos y observabilidad.

---

> **Nota final:** este documento se generó a partir de la revisión directa del código fuente, la configuración, los assets y las pruebas del repositorio. Las rutas, nombres de archivos, versiones y comportamientos descritos corresponden al estado actual del proyecto.
