import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../dominio/modelos.dart';

typedef Borrador = ({
  Sucursal sucursal,
  List<LineaPedido> lineas,
  String? solicitud,
});

class CarritoLocal {
  CarritoLocal(this._preferencias);

  final SharedPreferences _preferencias;
  Future<void> _pendiente = Future.value();

  static Future<CarritoLocal?> abrir() async {
    try {
      return CarritoLocal(await SharedPreferences.getInstance());
    } catch (_) {
      return null;
    }
  }

  String _clave(String uid) => 'miga.carrito.v1.$uid';
  String _claveVisto(String uid) => 'miga.avisos_vistos.v1.$uid';

  DateTime? leerUltimoAvisoVisto(String uid) {
    final texto = _preferencias.getString(_claveVisto(uid));
    return texto == null ? null : DateTime.tryParse(texto)?.toLocal();
  }

  Future<void> guardarUltimoAvisoVisto(String uid, DateTime fecha) async {
    await _preferencias.setString(
      _claveVisto(uid),
      fecha.toUtc().toIso8601String(),
    );
  }

  Borrador? leer(String uid, Catalogo catalogo) {
    try {
      final texto = _preferencias.getString(_clave(uid));
      if (texto == null) return null;
      final datos = jsonDecode(texto) as Json;
      final sucursal = catalogo.sucursales
          .where((s) => s.id == datos['sucursal'])
          .firstOrNull;
      final items = datos['items'] as List;
      final lineas = items
          .take(40)
          .map((item) => _leerLinea(item, catalogo))
          .whereType<LineaPedido>()
          .toList();
      final id = datos['solicitud'];
      // Un reintento solo conserva su identificador si restaura el mismo pedido.
      final solicitud =
          sucursal != null &&
              lineas.isNotEmpty &&
              lineas.length == items.length &&
              id is String &&
              RegExp(r'^[a-f0-9]{32}$').hasMatch(id)
          ? id
          : null;
      return (
        sucursal: sucursal ?? catalogo.sucursales.first,
        lineas: lineas,
        solicitud: solicitud,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  LineaPedido? _leerLinea(Object? item, Catalogo catalogo) {
    if (item is! Json) return null;
    final id = item['producto'];
    final cantidad = item['cantidad'];
    if (id is! String || cantidad is! int || cantidad < 1 || cantidad > 20) {
      return null;
    }
    final producto = catalogo.buscar(id);
    if (producto == null) return null;
    if (!producto.bebida) return LineaPedido(producto, cantidad, null);
    final json = item['opciones'];
    if (json is! Json) return null;
    try {
      final opciones = OpcionesBebida.desdeJson(json);
      if (!catalogo.tamanos.containsKey(opciones.tamano) ||
          !catalogo.leches.containsKey(opciones.leche) ||
          !const ['Caliente', 'Con hielo'].contains(opciones.temperatura) ||
          opciones.extras.length != opciones.extras.toSet().length ||
          !opciones.extras.every(catalogo.extras.containsKey)) {
        return null;
      }
      return LineaPedido(producto, cantidad, opciones);
    } on TypeError {
      return null;
    }
  }

  Future<void> guardar(String uid, Borrador borrador) {
    final texto = jsonEncode({
      'sucursal': borrador.sucursal.id,
      'items': borrador.lineas.map((linea) => linea.aJson()).toList(),
      'solicitud': borrador.solicitud,
    });
    final escritura = _pendiente.then((_) async {
      if (!await _preferencias.setString(_clave(uid), texto)) {
        throw StateError('No se pudo escribir el borrador.');
      }
    });
    _pendiente = escritura.then<void>((_) {}, onError: (Object _) {});
    return escritura;
  }

  Future<void> esperarEscrituras() => _pendiente;
}
