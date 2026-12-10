import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:pry_notificaciones_push/datos/cafeteria_api.dart';
import 'package:pry_notificaciones_push/dominio/modelos.dart';
import 'package:pry_notificaciones_push/presentacion/cafeteria_viewmodel.dart';
import 'package:pry_notificaciones_push/presentacion/carta.dart';
import 'package:pry_notificaciones_push/presentacion/entrada.dart';
import 'package:pry_notificaciones_push/presentacion/pedidos.dart';
import 'package:pry_notificaciones_push/presentacion/tema.dart';

void main() {
  final catalogo = Catalogo(
    jsonDecode(File('assets/catalogo.json').readAsStringSync()) as Json,
  );

  for (final size in [const Size(375, 812), const Size(812, 375)]) {
    testWidgets('La carta cabe en $size y permite agregar al carrito', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final modelo = CafeteriaViewModel(
        catalogo,
        CafeteriaApi(() async => null),
        'prueba',
      );
      addTearDown(modelo.dispose);
      Widget app(Widget child) => ChangeNotifierProvider.value(
        value: modelo,
        child: MaterialApp(
          theme: temaMiga,
          home: Scaffold(body: child),
        ),
      );
      await tester.pumpWidget(app(const CartaView()));
      await tester.pumpAndSettle();
      final agregar = find.byTooltip('Agregar Flat White');
      await tester.ensureVisible(agregar);
      await tester.pumpAndSettle();
      await tester.tap(agregar);
      await tester.pumpAndSettle();
      expect(modelo.cantidad, 1);
      expect(modelo.total, 350);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('La campana agrupa avisos y ordena los estados de cada pedido', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Aviso aviso(String id, String codigo, String titulo, int minuto) => Aviso({
      'pedidoId': id,
      'titulo': titulo,
      'cuerpo': 'Pedido #$codigo · Campus',
      'creado': DateTime(2026, 12, 6, 10, minuto).toIso8601String(),
    });

    final modelo =
        CafeteriaViewModel(catalogo, CafeteriaApi(() async => null), 'prueba')
          ..avisos = [
            aviso('a', '0180', 'Entregado', 4),
            aviso('a', '0180', 'Pedido registrado', 1),
            aviso('b', '0191', 'Otro pedido registrado', 2),
            aviso('a', '0180', 'Listo', 3),
            aviso('a', '0180', 'En preparación', 2),
          ];
    addTearDown(modelo.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: modelo,
        child: MaterialApp(
          theme: temaMiga,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => mostrarAvisos(context),
                child: const Text('Abrir avisos'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir avisos'));
    await tester.pumpAndSettle();

    expect(find.text('Pedido #0180'), findsOneWidget);
    expect(find.text('Pedido #0191'), findsOneWidget);
    final posiciones = [
      'Pedido registrado',
      'En preparación',
      'Listo',
      'Entregado',
    ].map((titulo) => tester.getTopLeft(find.text(titulo)).dy).toList();
    expect(posiciones, orderedEquals([...posiciones]..sort()));
    expect(find.text('Otro pedido registrado'), findsNothing);

    await tester.tap(find.text('Pedido #0191'));
    await tester.pumpAndSettle();
    expect(find.text('Otro pedido registrado'), findsOneWidget);
    expect(modelo.avisosSinLeer, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pulsación larga abre el menú contextual de un producto', (
    tester,
  ) async {
    final modelo = CafeteriaViewModel(
      catalogo,
      CafeteriaApi(() async => null),
      'prueba',
    );
    addTearDown(modelo.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: modelo,
        child: MaterialApp(
          theme: temaMiga,
          home: const Scaffold(body: CartaView()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Flat White'));
    await tester.pumpAndSettle();

    expect(find.text('Personalizar'), findsOneWidget);
    expect(find.text('Agregar al pedido'), findsOneWidget);

    await tester.tap(find.text('Agregar al pedido'));
    await tester.pumpAndSettle();
    expect(modelo.cantidad, 1);
  });

  testWidgets('AccesoView muestra el diálogo de recuperación de contraseña', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: temaMiga, home: const AccesoView()),
    );
    expect(find.text('¿Olvidaste tu contraseña?'), findsOneWidget);
    await tester.tap(find.text('¿Olvidaste tu contraseña?'));
    await tester.pumpAndSettle();
    expect(find.text('Recuperar contraseña'), findsOneWidget);
  });
}
