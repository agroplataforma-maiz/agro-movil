import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class SharedPreferencesService {
  static const String tokenKey = 'access_token';

  Future<void> guardarToken(String token) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(tokenKey, token);
  }

  Future<String?> obtenerToken() async {
    final prefs = await SharedPreferences.getInstance();

    final token = prefs.getString(tokenKey);

    if (token == null || token.isEmpty) {
      return null;
    }

    // Obtener fecha de expiración
    final expiracion = _obtenerExpiracionDesdeToken(token);

    if (expiracion == null) {
      return token;
    }

    // Token expirado
    if (!DateTime.now().isBefore(expiracion)) {
      print('TOKEN EXPIRADO. Eliminando token local.');

      await prefs.remove(tokenKey);

      return null;
    }

    // Token vigente
    return token;
  }

  Future<void> eliminarToken() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(tokenKey);
  }

  DateTime? _obtenerExpiracionDesdeToken(String token) {
    try {
      final partes = token.split('.');

      if (partes.length != 3) {
        print('El token no tiene formato JWT.');
        return null;
      }

      final payload = partes[1];

      final payloadNormalizado = base64Url.normalize(payload);

      final payloadBytes = base64Url.decode(payloadNormalizado);

      final payloadString = utf8.decode(payloadBytes);

      final payloadJson = jsonDecode(payloadString);

      final exp = payloadJson['exp'];

      if (exp == null) {
        print('El token no contiene exp.');
        return null;
      }

      final fechaExpiracion = DateTime.fromMillisecondsSinceEpoch(
        int.parse(exp.toString()) * 1000,
        isUtc: true,
      ).toLocal();

      return fechaExpiracion;
    } catch (e) {
      print('Error leyendo expiración del token: $e');

      return null;
    }
  }

  Future<DateTime?> obtenerExpiracionToken() async {
    final prefs = await SharedPreferences.getInstance();

    final token = prefs.getString(tokenKey);

    if (token == null || token.isEmpty) {
      return null;
    }

    return _obtenerExpiracionDesdeToken(token);
  }
}
