import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'datos/cafeteria_api.dart';
import 'datos/carrito_local.dart';
import 'dominio/modelos.dart';
import 'firebase_options.dart';
import 'presentacion/cafeteria_viewmodel.dart';
import 'presentacion/entrada.dart';
import 'presentacion/pedidos.dart';
import 'presentacion/tema.dart';
import 'rutas.dart';

@pragma('vm:entry-point')
Future<void> avisoEnSegundoPlano(RemoteMessage mensaje) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseMessaging.onBackgroundMessage(avisoEnSegundoPlano);
    final texto = await rootBundle.loadString('assets/catalogo.json');
    final carritoLocal = await CarritoLocal.abrir();
    runApp(
      MigaApp(
        catalogo: Catalogo(jsonDecode(texto) as Json),
        carritoLocal: carritoLocal,
      ),
    );
  } catch (_) {
    runApp(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: temaMiga,
        home: const Scaffold(
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No se pudo iniciar Miga. Revisa la configuración de Firebase.',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MigaApp extends StatefulWidget {
  const MigaApp({
    super.key,
    required this.catalogo,
    required this.carritoLocal,
  });
  final Catalogo catalogo;
  final CarritoLocal? carritoLocal;

  @override
  State<MigaApp> createState() => _MigaAppState();
}

class _MigaAppState extends State<MigaApp> {
  late final Future<void> _permisoInicial;

  @override
  void initState() {
    super.initState();
    _permisoInicial = WidgetsBinding.instance.endOfFrame.then(
      (_) => _solicitarPermisoInicial(),
    );
  }

  Future<void> _solicitarPermisoInicial() async {
    if (kIsWeb) return;
    try {
      const clave = 'miga.permiso_notificaciones_consultado';
      final preferencias = await SharedPreferences.getInstance();
      if (preferencias.getBool(clave) == true) return;

      final mensajes = FirebaseMessaging.instance;
      final permisos = await mensajes.getNotificationSettings();
      if (permisos.authorizationStatus == AuthorizationStatus.denied ||
          permisos.authorizationStatus == AuthorizationStatus.notDetermined) {
        await mensajes.requestPermission();
      }
      await preferencias.setBool(clave, true);
    } catch (_) {
      debugPrint('Miga no pudo consultar el permiso de notificaciones.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = FirebaseAuth.instance;
    return StreamBuilder<User?>(
      stream: auth.authStateChanges(),
      initialData: auth.currentUser,
      builder: (_, sesion) {
        final usuario = sesion.data;
        if (usuario == null) {
          return MaterialApp(
            title: 'Miga Café',
            debugShowCheckedModeBanner: false,
            theme: temaMiga,
            locale: const Locale('es', 'EC'),
            supportedLocales: const [Locale('es', 'EC')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: sesion.connectionState == ConnectionState.waiting
                ? const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  )
                : const AccesoView(),
          );
        }
        return ChangeNotifierProvider(
          key: ValueKey(usuario.uid),
          create: (_) => CafeteriaViewModel(
            widget.catalogo,
            CafeteriaApi(() => usuario.getIdToken()),
            usuario.uid,
            carritoLocal: widget.carritoLocal,
          )..iniciar(_permisoInicial),
          child: MaterialApp(
            title: 'Miga Café',
            debugShowCheckedModeBanner: false,
            theme: temaMiga,
            locale: const Locale('es', 'EC'),
            supportedLocales: const [Locale('es', 'EC')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: CafeteriaView(usuario: usuario),
            onGenerateRoute: (ajustes) {
              if (ajustes.name == Rutas.carrito) {
                return MaterialPageRoute<Pedido>(
                  settings: ajustes,
                  builder: (_) => const CarritoView(),
                );
              }
              final pedido = ajustes.arguments;
              if (ajustes.name == Rutas.seguimiento && pedido is Pedido) {
                return MaterialPageRoute<void>(
                  settings: ajustes,
                  builder: (_) => SeguimientoView(inicial: pedido),
                );
              }
              return null;
            },
          ),
        );
      },
    );
  }
}
