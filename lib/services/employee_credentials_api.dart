import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'firebase_environment.dart';

import 'package:flutter/foundation.dart';

/// En producción las contraseñas viajan por HTTPS; HTTP solo en emulador demo.
/// No se persisten ni se reintenta automáticamente una operación incierta.
class EmployeeCredentialsApi {
  static Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final emulator = FirebaseEnvironment.emulatorOrdersEnabled;
    final host = FirebaseEnvironment.emulatorHost;
    final base = emulator && host != null
        ? Uri(scheme: 'http', host: host, port: 3000)
        : Uri.tryParse(FirebaseEnvironment.apiUrl);
    if (base == null ||
        (!emulator && base.scheme != 'https') ||
        base.host.isEmpty ||
        base.userInfo.isNotEmpty ||
        base.hasQuery ||
        base.hasFragment) {
      throw StateError('La recuperación requiere el backend HTTPS de Render.');
    }
    final user = FirebaseEnvironment.auth.currentUser;
    if (user == null) throw StateError('Inicia sesión nuevamente.');
    final token = await user.getIdToken();
    if (token == null) throw StateError('Sesión no disponible.');
    final client = http.Client();
    try {
      final response = await client
          .post(
            base.resolve(path),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 120));
      if (kDebugMode) {
        debugPrint('[CREDENTIALS_API] HTTP ${response.statusCode} - $path');
      }
      final decoded = jsonDecode(response.body);
      if (response.statusCode != 200 ||
          decoded is! Map ||
          decoded['data'] is! Map) {
        final message = switch (response.statusCode) {
          400 => 'Solicitud o contraseña rechazada (HTTP 400).',
          401 => 'Sesión inválida. Inicia sesión nuevamente (HTTP 401).',
          403 => 'Operación no autorizada (HTTP 403).',
          404 =>
            'Ruta no encontrada. Verifica el despliegue de Render (HTTP 404).',
          409 => 'Conflicto durante la operación (HTTP 409).',
          412 => 'La cuenta o su vínculo requiere revisión (HTTP 412).',
          429 => 'Demasiadas solicitudes. Intenta más tarde (HTTP 429).',
          500 => 'Error interno del backend de Render (HTTP 500).',
          502 => 'El servidor no está disponible (HTTP 502).',
          503 => 'Operación no confirmada. Revisa el estado de la cuenta (HTTP 503).',
          504 => 'El servidor excedió el tiempo de respuesta (HTTP 504).',
          _ => 'Operación no confirmada (HTTP ${response.statusCode}).',
        };
        throw StateError(message);
      }
      return Map<String, dynamic>.from(decoded['data'] as Map);
    } on TimeoutException {
      throw StateError(
        'No se confirmó el resultado. Consulta el estado antes de reintentar.',
      );
    } on FormatException {
      throw StateError(
        'Respuesta no válida del servidor. Revisa el estado de la cuenta.',
      );
    } on http.ClientException {
      throw StateError(
        'No se confirmó el resultado. Revisa la conexión y el estado de la cuenta.',
      );
    } finally {
      client.close();
    }
  }

  static Future<String> reset(String uid, String motivo) async {
    final result = await _post(
      '/api/employees/${Uri.encodeComponent(uid)}/reset-password',
      {'motivo': motivo},
    );
    final password = result['passwordTemporal'];
    if (password is! String || password.isEmpty) {
      throw StateError(
        'No se recibió la contraseña temporal. Consulta el estado de la cuenta.',
      );
    }
    return password;
  }

  static Future<void> change(String password) async {
    await _post('/api/employees/change-password', {'password': password});
  }
}
