import 'dart:async';
import 'dart:math';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../datos/cafeteria_api.dart';
import '../datos/carrito_local.dart';
import '../datos/notificaciones_locales.dart';
import '../dominio/modelos.dart';

class CafeteriaViewModel extends ChangeNotifier with WidgetsBindingObserver {
  CafeteriaViewModel(
    this.catalogo,
    this.api,
    this.uid, {
    CarritoLocal? carritoLocal,
    NotificacionesLocales? notificacionesLocales,
  }) : _carritoLocal = carritoLocal,
       _notificacionesLocales = notificacionesLocales ?? NotificacionesLocales(),
       sucursal = catalogo.sucursales.first {
    _ultimoAvisoVisto = carritoLocal?.leerUltimoAvisoVisto(uid);
    final borrador = carritoLocal?.leer(uid, catalogo);
    if (borrador != null) {
      sucursal = borrador.sucursal;
      _carrito.addAll(borrador.lineas);
      _solicitud = borrador.solicitud;
    }
  }
  final Catalogo catalogo;
  final CafeteriaApi api;
  final String uid;
  final CarritoLocal? _carritoLocal;
  final NotificacionesLocales _notificacionesLocales;
  DateTime? _ultimoAvisoVisto;
  final List<LineaPedido> _carrito = [];
  List<Pedido> pedidos = [], gestion = [];
  List<Aviso> avisos = [];
  Sucursal sucursal;
  String? error, errorPush;
  String? _errorCarrito;
  String? get errorCarrito => _carritoLocal == null
      ? 'No está disponible el guardado local del carrito.'
      : _errorCarrito;
  bool cargando = false, confirmando = false, personal = false;
  bool _pushActivo = false;
  bool _cerrado = false, _saliendo = false;
  Future<void>? _carga;
  late final Future<void> _permisoInicial;
  Future<void>? _registroPush;
  String? _solicitud, _fid;
  Timer? _reloj;
  final _suscripciones = <StreamSubscription<dynamic>>[];
  final _push = StreamController<RemoteMessage>.broadcast();
  Stream<RemoteMessage> get mensajes => _push.stream;
  String? pedidoAbiertoDesdePush;

  List<LineaPedido> get carrito => List.unmodifiable(_carrito);
  int get cantidad => _carrito.fold(0, (n, linea) => n + linea.cantidad);
  int get total => _carrito.fold(0, (n, linea) => n + linea.subtotal(catalogo));
  int get avisosSinLeer {
    final visto = _ultimoAvisoVisto;
    if (visto == null) return avisos.length;
    return avisos.where((a) => a.creado.isAfter(visto)).length;
  }

  void marcarAvisosVistos() {
    final marca = avisos.isEmpty
        ? DateTime.now()
        : avisos
              .map((a) => a.creado)
              .reduce((a, b) => a.isAfter(b) ? a : b);
    if (_ultimoAvisoVisto != null && !marca.isAfter(_ultimoAvisoVisto!)) return;
    _ultimoAvisoVisto = marca;
    final local = _carritoLocal;
    if (local != null) {
      unawaited(local.guardarUltimoAvisoVisto(uid, marca));
    }
    notifyListeners();
  }

  void iniciar(Future<void> permisoInicial) {
    _permisoInicial = permisoInicial;
    WidgetsBinding.instance.addObserver(this);
    unawaited(
      _notificacionesLocales.iniciar(
        alTocar: (pedidoId) {
          if (_cerrado || _saliendo) return;
          pedidoAbiertoDesdePush = pedidoId;
          notifyListeners();
        },
      ),
    );
    unawaited(recargar());
    _reloj = Timer.periodic(const Duration(seconds: 18), (_) {
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        unawaited(recargar(silencioso: true));
      }
    });
    final mensajeria = FirebaseMessaging.instance;
    _suscripciones.addAll([
      mensajeria.onRegistered.listen((fid) => unawaited(_registrar(fid))),
      FirebaseMessaging.onMessage.listen((m) => _recibir(m, abrir: false)),
      FirebaseMessaging.onMessageOpenedApp.listen(
        (m) => _recibir(m, abrir: true),
      ),
    ]);
    unawaited(_leerAvisoInicial(mensajeria));
    unawaited(_sincronizarPush());
  }

  Future<void> _leerAvisoInicial(FirebaseMessaging mensajeria) async {
    try {
      final inicial = await mensajeria.getInitialMessage();
      if (inicial != null) _recibir(inicial, abrir: true);
    } catch (_) {
      // La bandeja puede cargarse aunque falle la lectura del aviso de inicio.
    }
  }

  Future<void> _sincronizarPush() {
    if (_cerrado || _saliendo || _pushActivo) return Future.value();
    return _registroPush ??= _vincularSiHayPermiso().whenComplete(
      () => _registroPush = null,
    );
  }

  Future<void> _vincularSiHayPermiso() async {
    try {
      await _permisoInicial;
      if (_cerrado || _saliendo) return;
      final m = FirebaseMessaging.instance;
      final permisos = await m.getNotificationSettings();
      if (permisos.authorizationStatus != AuthorizationStatus.authorized &&
          permisos.authorizationStatus != AuthorizationStatus.provisional) {
        return;
      }
      if (_cerrado || _saliendo) return;
      final fid = _fid;
      if (fid == null) {
        await m.register();
      } else {
        await _registrar(fid);
      }
    } catch (_) {
      if (!_cerrado && !_saliendo) {
        errorPush =
            'No se pudo conectar con las notificaciones del dispositivo.';
        notifyListeners();
      }
    }
  }

  Future<void> _registrar(String fid) async {
    if (_cerrado || _saliendo) return;
    try {
      final anterior = _fid;
      _fid = fid;
      if (anterior != null && anterior != fid) await api.desvincular(anterior);
      if (_cerrado || _saliendo) return;
      await api.vincular(fid);
      _pushActivo = true;
      errorPush = null;
    } catch (_) {
      _pushActivo = false;
      errorPush = 'No se pudo vincular el dispositivo con la cafetería.';
    }
    if (!_cerrado && !_saliendo) notifyListeners();
  }

  void _recibir(RemoteMessage mensaje, {required bool abrir}) {
    if (_cerrado || _saliendo || mensaje.data['uid'] != uid) return;
    final pedidoId = mensaje.data['pedidoId']?.toString();
    if (abrir) pedidoAbiertoDesdePush = pedidoId;
    if (!abrir) {
      _push.add(mensaje);
      unawaited(
        _notificacionesLocales.mostrar(
          id: (mensaje.messageId ?? pedidoId ?? DateTime.now().toIso8601String())
              .hashCode,
          titulo: mensaje.notification?.title ?? 'Miga Café',
          cuerpo:
              mensaje.notification?.body ?? 'Tu pedido cambió de estado.',
          pedidoId: pedidoId,
        ),
      );
    }
    notifyListeners();
    unawaited(recargar());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(recargar(silencioso: true));
      unawaited(_sincronizarPush());
    }
  }

  Future<void> recargar({bool silencioso = false}) {
    if (_cerrado || _saliendo) return Future.value();
    return _carga ??= _cargarPanel(silencioso)
        .whenComplete(() => _carga = null);
  }

  Future<void> _cargarPanel(bool silencioso) async {
    if (!silencioso) {
      cargando = true;
      error = null;
      notifyListeners();
    }
    try {
      final json = await api.panel();
      pedidos = (json['pedidos'] as List)
          .map((p) => Pedido(p as Json))
          .toList();
      avisos = (json['avisos'] as List).map((a) => Aviso(a as Json)).toList();
      personal = json['personal'] == true;
      error = null;
    } catch (e) {
      error = e.toString();
    } finally {
      cargando = false;
      if (!_cerrado) notifyListeners();
    }
  }

  void elegirSucursal(Sucursal local) {
    if (confirmando || sucursal.id == local.id) return;
    sucursal = local;
    _carritoCambio();
  }

  void _carritoCambio() {
    _solicitud = null;
    unawaited(_guardarCarrito());
    notifyListeners();
  }

  Future<void> _guardarCarrito() async {
    final local = _carritoLocal;
    if (local == null) return;
    String? aviso;
    try {
      await local.guardar(uid, (
        sucursal: sucursal,
        lineas: _carrito,
        solicitud: _solicitud,
      ));
    } catch (_) {
      aviso = 'No se pudo guardar el carrito en este dispositivo.';
    }
    if (_errorCarrito != aviso) {
      _errorCarrito = aviso;
      if (!_cerrado) notifyListeners();
    }
  }

  bool agregar(
    Producto producto, {
    int unidades = 1,
    OpcionesBebida? opciones,
  }) {
    if (confirmando || unidades < 1 || unidades > 20) return false;
    final config = producto.bebida
        ? opciones ??
              OpcionesBebida(
                temperatura: producto.frio ? 'Con hielo' : 'Caliente',
              )
        : null;
    final linea = LineaPedido(producto, unidades, config);
    final indice = _carrito.indexWhere((i) => i.clave == linea.clave);
    if (indice >= 0) {
      final nuevas = _carrito[indice].cantidad + unidades;
      if (nuevas > 20) return false;
      _carrito[indice] = linea.conCantidad(nuevas);
    } else {
      if (_carrito.length >= 40) return false;
      _carrito.add(linea);
    }
    _carritoCambio();
    return true;
  }

  void cambiarCantidad(LineaPedido linea, int nueva) {
    if (confirmando || nueva < 0 || nueva > 20) return;
    final indice = _carrito.indexWhere((i) => i.clave == linea.clave);
    if (indice < 0) return;
    if (nueva == 0) {
      _carrito.removeAt(indice);
    } else {
      _carrito[indice] = linea.conCantidad(nueva);
    }
    _carritoCambio();
  }

  int repetir(Pedido pedido) {
    int agregadas = 0;
    for (final item in pedido.items) {
      final producto = catalogo.buscar(item['producto'] as String);
      if (producto == null) continue;
      final opciones = item['opciones'] as Json;
      if (agregar(
        producto,
        unidades: item['cantidad'] as int,
        opciones: opciones.isEmpty ? null : OpcionesBebida.desdeJson(opciones),
      )) {
        agregadas++;
      }
    }
    return agregadas;
  }

  Future<Pedido?> confirmar() async {
    if (_carrito.isEmpty || confirmando) return null;
    final random = Random.secure();
    _solicitud ??= List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    confirmando = true;
    notifyListeners();
    try {
      // Si hay que reintentar después de cerrar la app, se reutiliza la solicitud.
      await _guardarCarrito();
      final pedido = await api.crearPedido({
        'solicitud': _solicitud,
        'sucursal': sucursal.id,
        'items': _carrito.map((l) => l.aJson()).toList(),
      });
      _carrito.clear();
      _solicitud = null;
      await _guardarCarrito();
      pedidos = [pedido, ...pedidos.where((p) => p.id != pedido.id)];
      unawaited(recargar(silencioso: true));
      return pedido;
    } finally {
      confirmando = false;
      if (!_cerrado) notifyListeners();
    }
  }

  Future<void> cargarGestion() async {
    final json = await api.gestion();
    gestion = (json['pedidos'] as List).map((p) => Pedido(p as Json)).toList();
    if (!_cerrado) notifyListeners();
  }

  Future<void> avanzar(Pedido pedido) async {
    if (pedido.paso >= 0 && pedido.paso < estados.length - 1) {
      await api.actualizarEstado(pedido.id, estados[pedido.paso + 1]);
      await cargarGestion();
    }
  }

  Future<String> reenviarAviso(Pedido pedido) async {
    final avisoId = pedido.ultimoAvisoId.isNotEmpty
        ? pedido.ultimoAvisoId
        : '${pedido.id}_${pedido.estado}';
    final estadoEnvio = await api.reenviarAviso(avisoId);
    await cargarGestion();
    return estadoEnvio;
  }

  Future<void> desvincularAlSalir() async {
    _saliendo = true;
    try {
      await _carritoLocal?.esperarEscrituras();
      bool desvinculado = false;
      if (_fid != null) {
        try {
          await api.desvincular(_fid!);
          desvinculado = true;
        } catch (_) {
          // La instalación también puede revocarse directamente en FCM.
        }
      }
      try {
        await FirebaseMessaging.instance.unregister();
      } catch (_) {
        if (!desvinculado && _fid != null) {
          throw const ErrorApi(
            'No se pudo desvincular el dispositivo. Vuelve a intentar.',
          );
        }
      }
    } finally {
      _saliendo = false;
    }
  }

  @override
  void dispose() {
    _cerrado = true;
    _reloj?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    for (final s in _suscripciones) {
      unawaited(s.cancel());
    }
    unawaited(_push.close());
    api.cerrar();
    super.dispose();
  }
}
