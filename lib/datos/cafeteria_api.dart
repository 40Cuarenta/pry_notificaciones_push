import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../dominio/modelos.dart';

class ErrorApi implements Exception {
  const ErrorApi(this.mensaje);
  final String mensaje;
  @override
  String toString() => mensaje;
}

class CafeteriaApi {
  CafeteriaApi(this.obtenerToken, {http.Client? cliente})
    : _cliente = cliente ?? http.Client();
  final Future<String?> Function() obtenerToken;
  final http.Client _cliente;

  String get _base {
    const definida = String.fromEnvironment('API_URL');
    if (definida.isNotEmpty) {
      final uri = Uri.tryParse(definida);
      if (uri == null ||
          !uri.hasAuthority ||
          !(uri.scheme == 'https' || (!kReleaseMode && uri.scheme == 'http'))) {
        throw const ErrorApi('Configura una URL válida para la API.');
      }
      return definida.replaceFirst(RegExp(r'/+$'), '');
    }
    if (kReleaseMode) {
      throw const ErrorApi(
        'Esta versión requiere configurar la URL HTTPS de la API.',
      );
    }
    return !kIsWeb && Platform.isAndroid
        ? 'http://10.0.2.2:8080'
        : 'http://127.0.0.1:8080';
  }

  Future<Json> _solicitar(String metodo, String ruta, [Json? datos]) async {
    try {
      final token = await obtenerToken().timeout(const Duration(seconds: 12));
      if (token == null) throw const ErrorApi('Inicia sesión de nuevo.');
      final solicitud = http.Request(metodo, Uri.parse('$_base/api$ruta'))
        ..headers['Authorization'] = 'Bearer $token';
      if (datos != null) {
        solicitud.headers['Content-Type'] = 'application/json; charset=utf-8';
        solicitud.body = jsonEncode(datos);
      }
      final respuesta = await _cliente
          .send(solicitud)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 25));
      final json = respuesta.bodyBytes.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(utf8.decode(respuesta.bodyBytes)) as Json;
      if (respuesta.statusCode < 200 || respuesta.statusCode >= 300) {
        throw ErrorApi(
          json['error']?.toString() ?? 'La operación no se pudo completar.',
        );
      }
      return json;
    } on ErrorApi {
      rethrow;
    } on TimeoutException {
      throw const ErrorApi('El servidor tarda en responder. Intenta de nuevo.');
    } catch (_) {
      throw const ErrorApi('No se pudo conectar con la API de la cafetería.');
    }
  }

  Future<Json> panel() => _solicitar('GET', '/panel');
  Future<Json> gestion() => _solicitar('GET', '/gestion');
  Future<Pedido> crearPedido(Json datos) async =>
      Pedido((await _solicitar('POST', '/pedidos', datos))['pedido'] as Json);
  Future<void> actualizarEstado(String id, String estado) async =>
      _solicitar('PATCH', '/pedidos/$id/estado', {'estado': estado});
  Future<String> reenviarAviso(String avisoId) async =>
      ((await _solicitar('POST', '/avisos/$avisoId/reenviar'))['envio']
          as String?) ??
      'error';
  Future<void> vincular(String fid) async =>
      _solicitar('PUT', '/dispositivo', {'fid': fid});
  Future<void> desvincular(String fid) async =>
      _solicitar('DELETE', '/dispositivo', {'fid': fid});
  void cerrar() => _cliente.close();
}
