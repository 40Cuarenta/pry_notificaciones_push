import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificacionesLocales {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _iniciado = false;

  Future<void> iniciar({void Function(String pedidoId)? alTocar}) async {
    if (kIsWeb || _iniciado) return;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
        onDidReceiveNotificationResponse: (respuesta) {
          final payload = respuesta.payload;
          if (payload != null && payload.isNotEmpty) {
            alTocar?.call(payload);
          }
        },
      );
      _iniciado = true;
    } catch (_) {
      // En pruebas o entornos sin canal nativo se omite sin fallar.
    }
  }

  Future<void> mostrar({
    required int id,
    required String titulo,
    required String cuerpo,
    String? pedidoId,
  }) async {
    if (kIsWeb || !_iniciado) return;
    try {
      await _plugin.show(
        id: id,
        title: titulo,
        body: cuerpo,
        payload: pedidoId,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'miga_pedidos',
            'Avisos de pedidos',
            channelDescription: 'Notificaciones de estado de tus pedidos en Miga Café.',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
    } catch (_) {
      // El aviso sigue disponible dentro de la campana de la aplicación.
    }
  }
}
