import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pry_notificaciones_push/datos/cafeteria_api.dart';
import 'package:pry_notificaciones_push/datos/carrito_local.dart';
import 'package:pry_notificaciones_push/dominio/modelos.dart';
import 'package:pry_notificaciones_push/presentacion/cafeteria_viewmodel.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('restaura el carrito por cuenta, conserva el reintento y limpia al confirmar', () async {
    SharedPreferences.setMockInitialValues({});
    final catalogo = Catalogo(
      jsonDecode(File('assets/catalogo.json').readAsStringSync()) as Json,
    );
    final local = CarritoLocal(await SharedPreferences.getInstance());
    final solicitudes = <Json>[];
    CafeteriaApi api({bool fallar = false}) => CafeteriaApi(
      () async => 'token-de-prueba',
      cliente: MockClient((req) async {
        if (req.method == 'GET') {
          return http.Response('{"pedidos":[],"avisos":[]}', 200);
        }
        final body = jsonDecode(req.body) as Json;
        solicitudes.add(body);
        if (fallar) return http.Response('{"error":"Intenta de nuevo"}', 503);
        return http.Response(
          jsonEncode({
            'pedido': {
              'id': 'recibo',
              'codigo': '1234',
              'nombreSucursal': catalogo.sucursales.last.nombre,
              'estado': 'registrado',
              'creado': DateTime.utc(2026, 12, 4).toIso8601String(),
              'total': 950,
              'items': body['items'],
            },
          }),
          201,
        );
      }),
    );

    final inicial = CafeteriaViewModel(
      catalogo,
      api(fallar: true),
      'ariel',
      carritoLocal: local,
    );
    inicial.elegirSucursal(catalogo.sucursales.last);
    inicial.agregar(
      catalogo.buscar('latte')!,
      opciones: OpcionesBebida(
        tamano: 'Mediano',
        leche: 'Avena',
        extras: ['Vainilla'],
      ),
    );
    inicial.cambiarCantidad(inicial.carrito.single, 2);
    await expectLater(inicial.confirmar(), throwsA(isA<ErrorApi>()));
    inicial.dispose();

    final otro = CafeteriaViewModel(
      catalogo,
      api(),
      'otra-cuenta',
      carritoLocal: local,
    );
    addTearDown(otro.dispose);
    expect(otro.carrito, isEmpty);
    expect(otro.sucursal.id, catalogo.sucursales.first.id);

    final reabierto = CafeteriaViewModel(
      catalogo,
      api(),
      'ariel',
      carritoLocal: local,
    );
    addTearDown(reabierto.dispose);
    expect(reabierto.sucursal.id, catalogo.sucursales.last.id);
    expect(reabierto.carrito.single.cantidad, 2);
    expect(reabierto.carrito.single.opciones?.extras, ['Vainilla']);
    expect(reabierto.total, 900);

    expect((await reabierto.confirmar())?.codigo, '1234');
    expect(solicitudes[0], solicitudes[1]);
    expect(local.leer('ariel', catalogo)?.lineas, isEmpty);
    expect(
      local.leer('ariel', catalogo)?.sucursal.id,
      catalogo.sucursales.last.id,
    );
  });
}
