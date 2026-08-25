import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/usuario_model.dart';
import '../services/shared_preferences_service.dart';
import 'dart:async';
import 'dart:io';
import 'package:http_parser/http_parser.dart';

class CredencialesIncorrectasException implements Exception {
  final String mensaje;

  CredencialesIncorrectasException(this.mensaje);

  @override
  String toString() => mensaje;
}

class ServidorNoDisponibleException implements Exception {
  final String mensaje;

  ServidorNoDisponibleException(this.mensaje);

  @override
  String toString() => mensaje;
}

class ErrorServidorException implements Exception {
  final String mensaje;

  ErrorServidorException(this.mensaje);

  @override
  String toString() => mensaje;
}

class ApiService {
  static const String baseUrl =
      'https://unfunded-rafael-strophically.ngrok-free.dev';

  final SharedPreferencesService _sharedPreferences =
      SharedPreferencesService();

  Future<Map<String, dynamic>> enviarUsuario(Usuario usuario) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/register'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'username': usuario.username,
              'email': usuario.email,
              'password': usuario.password,
              'nombre_completo': usuario.nombreCompleto,
              'rol': usuario.rol,
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al registrar usuario: ${response.body}',
        );
      }
      print(
        '==============ANTES DE RECIBIR RESPUESTA==============================',
      );
      final datos = jsonDecode(response.body);

      if (datos is! Map<String, dynamic>) {
        throw ErrorServidorException(
          'El servidor devolvio una respuesta invalida.',
        );
      }

      return datos;
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<Map<String, dynamic>> iniciarSesionServidor({
    required String username,
    required String password,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/login'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'identificador': username, 'password': password}),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 401) {
        throw CredencialesIncorrectasException(
          'Usuario o contraseña incorrectos.',
        );
      }

      if (response.statusCode == 403) {
        throw CredencialesIncorrectasException(
          'No tienes autorizacion para iniciar sesion.',
        );
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'El servidor respondio con ${response.statusCode}.',
        );
      }

      final datos = jsonDecode(response.body);

      final token = datos['access_token'];

      if (token == null || token.toString().isEmpty) {
        throw ErrorServidorException('El servidor no devolvio un token.');
      }

      await _sharedPreferences.guardarToken(token.toString());

      return datos;
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<dynamic> obtenerUsuariosServidor() async {
    final token = await _sharedPreferences.obtenerToken();

    if (token == null || token.isEmpty) {
      throw Exception('No existe un token de autenticacion.');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/auth/usuarios'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    print('STATUS: ${response.statusCode}');
    print('BODY: ${response.body}');

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Error al obtener usuarios. '
        'Status: ${response.statusCode}. '
        'Respuesta: ${response.body}',
      );
    }

    try {
      return jsonDecode(response.body);
    } catch (e) {
      throw Exception(
        'El servidor respondio correctamente, '
        'pero la respuesta no es JSON valido: ${response.body}',
      );
    }
  }

  Future<String> probarConexion() async {
    final response = await http.get(Uri.parse(baseUrl));

    if (response.statusCode != 200) {
      throw Exception('Servidor respondio con ${response.statusCode}');
    }

    return response.body;
  }

  Future<Map<String, dynamic>> enviarFotoParcela({
  required String parcelaId,
  required File archivo,
  required String subtipo,
  required String descripcion,
}) async {
  try {
    final token = await _sharedPreferences.obtenerToken();

    if (token == null || token.isEmpty) {
      throw ErrorServidorException(
        'No existe un token de autenticacion.',
      );
    }

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/medios-parcela/upload'),
    );

    request.headers['Accept'] = 'application/json';
    request.headers['Authorization'] = 'Bearer $token';

    request.fields['parcela_id'] = parcelaId;
    request.fields['subtipo'] = subtipo;
    request.fields['descripcion'] = descripcion;

    request.files.add(
      await http.MultipartFile.fromPath(
        'archivo',
        archivo.path,
        filename: 'foto_parcela.jpg',
        contentType: MediaType('image', 'jpeg'),
      ),
    );

    final streamedResponse = await request.send().timeout(
      const Duration(seconds: 30),
    );

    final response = await http.Response.fromStream(
      streamedResponse,
    );

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw ErrorServidorException(
        'Error al enviar la imagen: '
        '${response.statusCode}. '
        '${response.body}',
      );
    }

    final datos = jsonDecode(response.body);

    if (datos is! Map<String, dynamic>) {
      throw ErrorServidorException(
        'El servidor devolvio una respuesta invalida.',
      );
    }

    return datos;
  } on SocketException {
    throw ServidorNoDisponibleException(
      'No hay conexion con el servidor.',
    );
  } on TimeoutException {
    throw ServidorNoDisponibleException(
      'El servidor no respondio a tiempo.',
    );
  }
}
}
