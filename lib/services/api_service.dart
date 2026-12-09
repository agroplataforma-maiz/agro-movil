import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/usuario_model.dart';
import '../services/shared_preferences_service.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http_parser/http_parser.dart';
import 'package:Agromaiz/models/imagen_parcela_model.dart';
import '../models/productor_model.dart';
import '../models/parcela_model.dart';
import 'package:Agromaiz/models/tecnico-productor_model.dart';
import 'package:Agromaiz/models/investigador_model.dart';
import 'package:Agromaiz/models/tecnico_model.dart';
import 'package:Agromaiz/models/asignaciones_tecnico_model.dart';
import 'package:Agromaiz/models/organizacion_model.dart';
import 'package:Agromaiz/models/ubicacion_model.dart';
import 'package:Agromaiz/models/parcela_seleccionable_model.dart';
import 'package:Agromaiz/models/comunidad_model.dart';
import 'package:Agromaiz/models/germoplasma_model.dart';
import 'package:Agromaiz/models/muestra_nutrimental_model.dart';
import 'package:Agromaiz/models/raza_maiz_model.dart';
import 'package:Agromaiz/models/color_grano_model.dart';
import 'package:Agromaiz/models/estado_conservacion_model.dart';
import 'package:Agromaiz/models/imagen_germoplasma_servidor_model.dart';
import 'package:Agromaiz/models/caracterizacion_maiz_model.dart';
import 'package:Agromaiz/models/informacion_agronomica_model.dart';
import 'package:Agromaiz/models/informacion_ambiental_model.dart';
import 'package:Agromaiz/models/historial_temporal_model.dart';
import 'package:Agromaiz/models/observaciones_fenologicas_model.dart';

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
  static const String baseUrl = //'https://agromaiz.mx/api';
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

  Future<void> desactivarUsuarioServidor(String usuarioId) async {
    final id = usuarioId.trim();

    if (id.isEmpty) {
      throw Exception('El ID del usuario está vacío.');
    }

    final token = await _sharedPreferences.obtenerToken();

    if (token == null || token.isEmpty) {
      throw Exception('No se encontró el token de autenticación.');
    }

    final url = Uri.parse(
      '$baseUrl/auth/usuarios/${Uri.encodeComponent(id)}/desactivar',
    );

    try {
      debugPrint('[DESACTIVAR USUARIO] ID enviado: $id');
      debugPrint('[DESACTIVAR USUARIO] Endpoint: $url');

      final response = await http
          .post(
            url,
            headers: {
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 20));

      debugPrint('[DESACTIVAR USUARIO] HTTP: ${response.statusCode}');
      debugPrint('[DESACTIVAR USUARIO] Respuesta: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 204) {
        return;
      }

      throw Exception('Error HTTP ${response.statusCode}: ${response.body}');
    } on TimeoutException {
      throw Exception('Se agotó el tiempo de espera al desactivar el usuario.');
    } catch (e) {
      debugPrint('[DESACTIVAR USUARIO] ERROR: $e');
      rethrow;
    }
  }

  Future<void> eliminarUsuarioServidor(String usuarioId) async {
    final id = usuarioId.trim();
    if (id.isEmpty) {
      throw ErrorServidorException(
        'El identificador del usuario es obligatorio.',
      );
    }
    final token = await _sharedPreferences.obtenerToken();
    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticación.');
    }

    try {
      final response = await http
          .delete(
            Uri.parse('$baseUrl/auth/usuarios/${Uri.encodeComponent(id)}'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 401) {
        throw ErrorServidorException(
          'La sesión ha expirado. Inicia sesión nuevamente.',
        );
      }
      if (response.statusCode == 403) {
        throw ErrorServidorException(
          'Solo los administradores pueden eliminar usuarios.',
        );
      }
      if (response.statusCode == 404) {
        throw ErrorServidorException('El usuario ya no existe en el servidor.');
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final detalle = utf8.decode(response.bodyBytes);
        throw ErrorServidorException(
          'Error al eliminar usuario (${response.statusCode}): $detalle',
        );
      }
      // No es necesario decodificar el cuerpo: algunos servidores devuelven 204.
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexión con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondió a tiempo.');
    }
  }

  Future<String> probarConexion() async {
    final response = await http.get(Uri.parse(baseUrl));

    if (response.statusCode != 200) {
      throw Exception('Servidor respondio con ${response.statusCode}');
    }

    return response.body;
  }

  Future<List<ParcelaSeleccionableModel>> obtenerParcelasUsuario() async {
    final token = await _sharedPreferences.obtenerToken();
    final response = await http.get(
      Uri.parse('$baseUrl/parcelas/mis-parcelas'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final List data = jsonDecode(response.body);

      return data
          .map(
            (item) => ParcelaSeleccionableModel.fromJson(
              item as Map<String, dynamic>,
            ),
          )
          .toList();
    }

    throw Exception('Error obteniendo las parcelas: ${response.statusCode}');
  }

  Future<List<ParcelaSeleccionableModel>> obtenerParcelasTecnico() async {
    final token = await _sharedPreferences.obtenerToken();

    final response = await http.get(
      Uri.parse('$baseUrl/parcelas/asignadas'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      final List resultados = data is List ? data : (data['results'] ?? []);

      return resultados
          .map((item) => ParcelaSeleccionableModel.fromJson(item))
          .toList();
    }

    throw Exception(
      'Error obteniendo parcelas del tecnico: ${response.statusCode}',
    );
  }

  Future<void> actualizarParcela(
    String parcelaId,
    Map<String, dynamic> cambios,
  ) async {
    final id = parcelaId.trim();
    if (id.isEmpty || id.startsWith('local_')) {
      throw ErrorServidorException('La parcela no tiene un UUID valido.');
    }
    if (cambios.isEmpty) return;
    final token = await _sharedPreferences.obtenerToken();
    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticacion.');
    }
    try {
      final response = await http
          .patch(
            Uri.parse('$baseUrl/parcelas/${Uri.encodeComponent(id)}'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(cambios),
          )
          .timeout(const Duration(seconds: 25));
      _validarRespuestaParcela(response, 'actualizar la parcela');
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<void> eliminarParcela(String parcelaId) async {
    final id = parcelaId.trim();
    if (id.isEmpty || id.startsWith('local_')) {
      throw ErrorServidorException('La parcela no tiene un UUID valido.');
    }
    final token = await _sharedPreferences.obtenerToken();
    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticacion.');
    }
    try {
      final response = await http
          .delete(
            Uri.parse('$baseUrl/parcelas/${Uri.encodeComponent(id)}'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 25));
      _validarRespuestaParcela(response, 'eliminar la parcela');
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  void _validarRespuestaParcela(http.Response response, String accion) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    if (response.statusCode == 401) {
      throw ErrorServidorException(
        'La sesion expiro. Inicia sesion nuevamente.',
      );
    }
    if (response.statusCode == 403) {
      throw ErrorServidorException('No tienes permiso para $accion.');
    }
    if (response.statusCode == 404) {
      throw ErrorServidorException('La parcela ya no existe en el servidor.');
    }
    throw ErrorServidorException(
      'No se pudo $accion (HTTP ${response.statusCode}): '
      '${utf8.decode(response.bodyBytes)}',
    );
  }

  Future<List<Map<String, dynamic>>> obtenerParcelasAdministracion({
    required String rol,
  }) async {
    if (rol != 'administrador' && rol != 'tecnico_campo') {
      throw ErrorServidorException(
        'No tienes permiso para administrar parcelas.',
      );
    }
    final token = await _sharedPreferences.obtenerToken();
    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticacion.');
    }

    Future<List<Map<String, dynamic>>> consultar(String ruta) async {
      final response = await http
          .get(
            Uri.parse('$baseUrl$ruta'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 25));
      _validarRespuestaParcela(response, 'consultar las parcelas');
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final dynamic lista = decoded is List
          ? decoded
          : decoded is Map
          ? (decoded['results'] ?? decoded['data'] ?? decoded['parcelas'])
          : null;
      if (lista is! List) {
        throw ErrorServidorException(
          'El servidor no devolvio una lista de parcelas.',
        );
      }
      return lista
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }

    if (rol == 'administrador') return consultar('/parcelas');

    final asignadas = await consultar('/parcelas/asignadas');
    final ids = asignadas
        .map((p) => (p['id'] ?? p['parcela_id'] ?? '').toString())
        .where((id) => id.isNotEmpty)
        .toSet();
    if (ids.isEmpty) return asignadas;
    try {
      final todas = await consultar('/parcelas');
      final completas = todas
          .where(
            (p) => ids.contains((p['id'] ?? p['parcela_id'] ?? '').toString()),
          )
          .toList();
      if (completas.isNotEmpty) {
        final porId = {
          for (final p in asignadas) (p['id'] ?? p['parcela_id']).toString(): p,
        };
        return completas.map((p) {
          final id = (p['id'] ?? p['parcela_id']).toString();
          return {...?porId[id], ...p};
        }).toList();
      }
    } catch (_) {}
    return asignadas;
  }

  Future<Map<String, dynamic>> enviarFotoParcela({
    required String parcelaId,
    required File archivo,
    required String nombreArchivo,
    String? subtipo,
    String? descripcion,
    String? uuidEnvio,
    required double latitud,
    required double longitud,
    double? altitudM,
    double? precisionGps,
  }) async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/medios-parcela/upload'),
      );

      request.headers['Accept'] = 'application/json';

      request.headers['Authorization'] = 'Bearer $token';

      request.fields['parcela_id'] = parcelaId;

      request.fields['latitud'] = latitud.toString();

      request.fields['longitud'] = longitud.toString();

      // Campos opcionales
      if (subtipo != null && subtipo.trim().isNotEmpty) {
        request.fields['subtipo'] = subtipo;
      }

      if (descripcion != null && descripcion.trim().isNotEmpty) {
        request.fields['descripcion'] = descripcion;
      }

      if (uuidEnvio != null && uuidEnvio.trim().isNotEmpty) {
        request.fields['uuid_envio'] = uuidEnvio;
      }

      if (altitudM != null) {
        request.fields['altitud_m'] = altitudM.toString();
      }

      if (precisionGps != null) {
        request.fields['precision_gps'] = precisionGps.toString();
      }

      request.files.add(
        await http.MultipartFile.fromPath(
          'archivo',
          archivo.path,
          filename: nombreArchivo,
          contentType: MediaType('image', 'jpeg'),
        ),
      );

      print('Enviando multipart al servidor:');

      print('parcela_id: ${request.fields['parcela_id']}');

      print('latitud: ${request.fields['latitud']}');

      print('longitud: ${request.fields['longitud']}');

      print('altitud_m: ${request.fields['altitud_m']}');

      print(
        'precision_gps: '
        '${request.fields['precision_gps']}',
      );

      print('subtipo: ${request.fields['subtipo']}');

      print(
        'descripcion: '
        '${request.fields['descripcion']}',
      );

      print(
        'uuid_envio: '
        '${request.fields['uuid_envio']}',
      );

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
      );

      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode < 200 || response.statusCode >= 300) {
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
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<Map<String, dynamic>> enviarFotoGermoplasma({
    required String germoplasmaId,
    required File archivo,
    required String nombreArchivo,
    String? subtipo,
    String? descripcion,
  }) async {
    try {
      final token = await _sharedPreferences.obtenerToken();
      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/germoplasma/$germoplasmaId/imagenes'),
      );
      request.headers['Accept'] = 'application/json';
      request.headers['Authorization'] = 'Bearer $token';
      if (subtipo != null && subtipo.trim().isNotEmpty) {
        request.fields['subtipo'] = subtipo.trim();
      }
      if (descripcion != null && descripcion.trim().isNotEmpty) {
        request.fields['descripcion'] = descripcion.trim();
      }
      request.files.add(
        await http.MultipartFile.fromPath(
          'archivo',
          archivo.path,
          filename: nombreArchivo,
          contentType: MediaType('image', 'jpeg'),
        ),
      );
      final streamed = await request.send().timeout(
        const Duration(seconds: 30),
      );
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al enviar imagen de germoplasma: ${response.statusCode}. ${response.body}',
        );
      }
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
      return {'respuesta': decoded};
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<List<ImagenGermoplasmaServidorModel>> obtenerImagenesGermoplasma(
    String germoplasmaId,
  ) async {
    try {
      final token = await _sharedPreferences.obtenerToken();
      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      final response = await http
          .get(
            Uri.parse('$baseUrl/germoplasma/$germoplasmaId/imagenes'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al obtener imagenes del germoplasma: '
          '${response.statusCode}. ${response.body}',
        );
      }

      final datos = jsonDecode(response.body);
      if (datos is! List) {
        throw ErrorServidorException(
          'El servidor no devolvio una lista de imagenes de germoplasma.',
        );
      }

      return datos
          .whereType<Map<String, dynamic>>()
          .map(ImagenGermoplasmaServidorModel.fromJson)
          .toList();
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<void> actualizarGermoplasma(
    String germoplasmaId,
    Map<String, dynamic> datos,
  ) async {
    final id = germoplasmaId.trim();
    if (id.isEmpty || id.startsWith('local_')) {
      throw ErrorServidorException(
        'El germoplasma no tiene un UUID valido del servidor.',
      );
    }
    final token = await _sharedPreferences.obtenerToken();
    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticacion.');
    }
    try {
      final response = await http
          .patch(
            Uri.parse('$baseUrl/agro/germoplasma/${Uri.encodeComponent(id)}'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(datos),
          )
          .timeout(const Duration(seconds: 25));
      _validarMutacionGermoplasma(response, 'actualizar el germoplasma');
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<void> eliminarGermoplasma(String germoplasmaId) async {
    final id = germoplasmaId.trim();
    if (id.isEmpty || id.startsWith('local_')) {
      throw ErrorServidorException(
        'El germoplasma no tiene un UUID valido del servidor.',
      );
    }
    final token = await _sharedPreferences.obtenerToken();
    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticacion.');
    }
    try {
      final response = await http
          .delete(
            Uri.parse('$baseUrl/agro/germoplasma/${Uri.encodeComponent(id)}'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 25));
      _validarMutacionGermoplasma(response, 'eliminar el germoplasma');
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<void> actualizarImagenGermoplasma({
    required String mongoId,
    File? archivo,
    String? subtipo,
    String? descripcion,
  }) async {
    final id = mongoId.trim();
    if (id.isEmpty) {
      throw ErrorServidorException('La fotografia no tiene mongo_id.');
    }
    final token = await _sharedPreferences.obtenerToken();
    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticacion.');
    }
    try {
      final request = http.MultipartRequest(
        'PATCH',
        Uri.parse('$baseUrl/germoplasma/imagenes/${Uri.encodeComponent(id)}'),
      );
      request.headers['Accept'] = 'application/json';
      request.headers['Authorization'] = 'Bearer $token';
      if (subtipo != null) request.fields['subtipo'] = subtipo;
      if (descripcion != null) request.fields['descripcion'] = descripcion;
      if (archivo != null) {
        final extension = archivo.path.split('.').last.toLowerCase();
        final tipo = extension == 'png'
            ? 'png'
            : extension == 'webp'
            ? 'webp'
            : 'jpeg';
        request.files.add(
          await http.MultipartFile.fromPath(
            'archivo',
            archivo.path,
            contentType: MediaType('image', tipo),
          ),
        );
      }
      final streamed = await request.send().timeout(
        const Duration(seconds: 35),
      );
      final response = await http.Response.fromStream(streamed);
      _validarMutacionGermoplasma(response, 'actualizar la fotografia');
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<void> eliminarImagenGermoplasma(String mongoId) async {
    final id = mongoId.trim();
    if (id.isEmpty) {
      throw ErrorServidorException('La fotografia no tiene mongo_id.');
    }
    final token = await _sharedPreferences.obtenerToken();
    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticacion.');
    }
    try {
      final response = await http
          .delete(
            Uri.parse(
              '$baseUrl/germoplasma/imagenes/${Uri.encodeComponent(id)}',
            ),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 25));
      _validarMutacionGermoplasma(response, 'eliminar la fotografia');
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  void _validarMutacionGermoplasma(http.Response response, String accion) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    if (response.statusCode == 401) {
      throw ErrorServidorException(
        'La sesion expiro. Inicia sesion nuevamente.',
      );
    }
    if (response.statusCode == 403) {
      throw ErrorServidorException('No tienes permiso para $accion.');
    }
    if (response.statusCode == 404) {
      throw ErrorServidorException('No se encontro el registro solicitado.');
    }
    final detalle = utf8.decode(response.bodyBytes);
    throw ErrorServidorException(
      'No se pudo $accion (HTTP ${response.statusCode}): $detalle',
    );
  }

  Future<List<ImagenParcelaModel>> obtenerMediosParcela() async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      final response = await http
          .get(
            Uri.parse('$baseUrl/medios-parcela'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      print('========== MEDIOS PARCELA JALANDO ==========');
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al obtener medios de parcela: '
          '${response.statusCode}. ${response.body}',
        );
      }

      final datos = jsonDecode(response.body);

      if (datos is! List) {
        throw ErrorServidorException('El servidor no devolvio una lista.');
      }

      final List<ImagenParcelaModel> resultados = [];

      for (final item in datos) {
        if (item is! Map<String, dynamic>) {
          continue;
        }

        final ubicacion = item['ubicacion'];

        if (ubicacion is! Map<String, dynamic>) {
          print(
            'Medio ignorado: no tiene ubicacion. '
            'parcela_id=${item['parcela_id']}',
          );
          continue;
        }

        final latitud = ubicacion['latitud'];
        final longitud = ubicacion['longitud'];

        if (latitud == null || longitud == null) {
          print(
            'Medio ignorado: coordenadas incompletas. '
            'parcela_id=${item['parcela_id']}',
          );
          continue;
        }

        resultados.add(
          ImagenParcelaModel(
            parcelaId: item['parcela_id'].toString(),
            rutaArchivo: item['url_temporal']?.toString() ?? '',
            nombreArchivo: item['nombre_archivo']?.toString() ?? '',
            subtipo: item['subtipo']?.toString(),
            descripcion: item['descripcion']?.toString(),
            uuidEnvio: item['uuid_envio']?.toString(),
            latitud: (latitud as num).toDouble(),
            longitud: (longitud as num).toDouble(),
            altitudM: (ubicacion['altitud_m'] as num?)?.toDouble(),
            precisionGps: (ubicacion['precision_gps'] as num?)?.toDouble(),
            fechaCreacion:
                item['creado_en']?.toString() ??
                DateTime.now().toIso8601String(),
            pesoKb: (item['peso_kb'] as num?)?.toInt(),
            sincronizado: 1,
          ),
        );
      }

      print('Coordenadas validas recibidas: ${resultados.length}');

      return resultados;
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<Map<String, dynamic>> crearParcela({
    required String nombre,
    required double superficieHa,
    required int sistemaManejoId,
    required String tenencia,
    required String topografia,
    String? productorId,
    String? ubicacionId,
    required String poligono,
    required double densidadPlantasHa,
    String? observacionesSitio,
  }) async {
    try {
      final token = await _sharedPreferences.obtenerToken();
      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }
      final datosEnviar = <String, dynamic>{
        'nombre': nombre,
        'superficie_ha': superficieHa,
        'sistema_manejo_id': sistemaManejoId,
        'tenencia': tenencia,
        'topografia': topografia,
        'ubicacion_id': ubicacionId,
        'poligono': poligono,
        'densidad_plantas_ha': densidadPlantasHa,
        'observaciones_sitio': observacionesSitio,
      };
      if (productorId != null && productorId.isNotEmpty) {
        datosEnviar['productor_id'] = productorId;
      }
      print('========== REGISTRAR PARCELA ==========');
      print(jsonEncode(datosEnviar));
      print('========================================');
      final response = await http
          .post(
            Uri.parse('$baseUrl/parcelas'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(datosEnviar),
          )
          .timeout(const Duration(seconds: 10));
      print('STATUS: ${response.statusCode}');
      print('BODY: ${response.body}');
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al registrar parcela: '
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
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  //////////////////////////////////
  Future<List<ParcelaModel>> obtenerParcelas() async {
    final token = await _sharedPreferences.obtenerToken();
    final response = await http.get(
      Uri.parse('$baseUrl/parcelas'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    print('===== OBTENER PARCELAS =====');
    print('Status: ${response.statusCode}');
    print('Body: ${response.body}');

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      print('Data decodificada: $data');

      final List resultados = data is List ? data : (data['results'] ?? []);

      final parcelas = resultados.map((json) {
        print('Parcela JSON: $json');

        final parcela = ParcelaModel.fromJson(json);

        print('ID: ${parcela.id}');
        print('Nombre: ${parcela.nombre}');
        print('Polígono: ${parcela.poligono}');

        return parcela;
      }).toList();

      print('Total parcelas convertidas: ${parcelas.length}');

      return parcelas;
    }

    throw Exception('Error al obtener parcelas: ${response.statusCode}');
  }

  Future<Map<String, dynamic>> crearInvestigador(
    Investigador investigador,
  ) async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      print('========== JSON INVESTIGADOR ==========');
      print(jsonEncode(investigador.toJson()));
      print('=======================================');

      final response = await http
          .post(
            Uri.parse('$baseUrl/social/investigadores'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(investigador.toJson()),
          )
          .timeout(const Duration(seconds: 10));

      print('========== REGISTRAR INVESTIGADOR ==========');
      print('STATUS: ${response.statusCode}');
      print('BODY: ${response.body}');

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al registrar investigador: '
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
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  /////////////////////////
  Future<Map<String, dynamic>> crearProductor(Productor productor) async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      print('========== JSON PRODUCTOR ==========');
      print(jsonEncode(productor.toJson()));
      print('====================================');

      final response = await http
          .post(
            Uri.parse('$baseUrl/productores'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(productor.toJson()),
          )
          .timeout(const Duration(seconds: 10));

      print('========== REGISTRAR PRODUCTOR ==========');
      print('STATUS: ${response.statusCode}');
      print('BODY: ${response.body}');

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al registrar productor: '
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
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<Map<String, dynamic>> crearTecnico(Tecnico tecnico) async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      print('========== JSON TECNICO ==========');
      print(jsonEncode(tecnico.toJson()));
      print('==================================');

      final response = await http
          .post(
            Uri.parse('$baseUrl/social/tecnicos'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(tecnico.toJson()),
          )
          .timeout(const Duration(seconds: 10));

      print('========== REGISTRAR TECNICO ==========');
      print('STATUS: ${response.statusCode}');
      print('BODY: ${response.body}');

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al registrar tecnico: '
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
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<Map<String, dynamic>> crearOrganizacion({
    required String nombre,
    required String descripcion,
    required String propietarioId,
  }) async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      final datosEnviar = {
        'nombre': nombre,
        'descripcion': descripcion,
        'propietario_id': propietarioId,
      };

      print('========== JSON ORGANIZACION ==========');
      print(jsonEncode(datosEnviar));
      print('=======================================');

      final response = await http
          .post(
            Uri.parse('$baseUrl/core/organizaciones'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(datosEnviar),
          )
          .timeout(const Duration(seconds: 10));

      print('========== REGISTRAR ORGANIZACION ==========');
      print('STATUS: ${response.statusCode}');
      print('BODY: ${response.body}');

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al registrar organizacion: '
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
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<void> agregarMiembroOrganizacion({
    required String organizacionId,
    required String usuarioId,
  }) async {
    final token = await _sharedPreferences.obtenerToken();
    final response = await http.post(
      Uri.parse('$baseUrl/core/organizaciones/$organizacionId/miembros'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'usuario_id': usuarioId}),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Error al agregar miembro: ${response.statusCode} ${response.body}',
      );
    }
  }

  Future<List<dynamic>> obtenerMiembrosOrganizacion(
    String organizacionId,
  ) async {
    final token = await _sharedPreferences.obtenerToken();
    final response = await http.get(
      Uri.parse('$baseUrl/core/organizaciones/$organizacionId/miembros'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    }

    throw Exception(
      'Error al obtener los miembros de la organizacion: '
      '${response.statusCode} ${response.body}',
    );
  }

  Future<Map<String, dynamic>> asignarTecnicoProductor(
    TecnicoProductorModel asignacion,
  ) async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      print('========== JSON ASIGNACION ==========');
      print(jsonEncode(asignacion.toMap()));
      print('======================================');

      final response = await http
          .post(
            Uri.parse('$baseUrl/social/tecnico-productor'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(asignacion.toMap()),
          )
          .timeout(const Duration(seconds: 10));

      print('========== ASIGNAR TECNICO PRODUCTOR ==========');
      print('STATUS: ${response.statusCode}');
      print('BODY: ${response.body}');

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al asignar productor: '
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
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<String> cambiarPassword({
    required String passwordActual,
    required String passwordNuevo,
  }) async {
    final token = await _sharedPreferences.obtenerToken();

    if (token == null || token.isEmpty) {
      throw Exception('No existe un token de autenticacion.');
    }

    final response = await http.put(
      Uri.parse('$baseUrl/auth/me/cambiar-password'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'password_actual': passwordActual,
        'password_nuevo': passwordNuevo,
      }),
    );

    print('STATUS: ${response.statusCode}');
    print('BODY: ${response.body}');

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Error al cambiar la contrasena. '
        'Status: ${response.statusCode}. '
        'Respuesta: ${response.body}',
      );
    }

    return response.body;
  }

  Future<Map<String, dynamic>> obtenerMiPerfil() async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw Exception('No hay una sesion activa. Inicia sesion nuevamente.');
      }

      final response = await http
          .get(
            Uri.parse('$baseUrl/auth/me'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body);

        if (data is! Map<String, dynamic>) {
          throw Exception('El servidor devolvio un perfil invalido.');
        }

        return data;
      }

      if (response.statusCode == 401 || response.statusCode == 403) {
        throw Exception('La sesion ha expirado. Inicia sesion nuevamente.');
      }

      throw Exception('No se pudo obtener el perfil del usuario.');
    } on SocketException {
      throw ServidorNoDisponibleException(
        'No se pudo conectar con el servidor.',
      );
    } on TimeoutException {
      throw ServidorNoDisponibleException(
        'El servidor tardo demasiado en responder.',
      );
    } on ServidorNoDisponibleException {
      rethrow;
    } catch (e) {
      throw ErrorServidorException(
        'No se pudo obtener la informacion del perfil.',
      );
    }
  }

  Future<dynamic> obtenerVisualizadores() async {
    final token = await _sharedPreferences.obtenerToken();

    if (token == null || token.isEmpty) {
      throw Exception('No existe un token de autenticacion.');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/productores/usuarios-visualizadores'),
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

  Future<List<AsignacionTecnicoProductor>>
  obtenerAsignacionesTecnicoProductor() async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      final response = await http
          .get(
            Uri.parse('$baseUrl/social/tecnico-productor'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      print('========== OBTENER ASIGNACIONES ==========');
      print('STATUS: ${response.statusCode}');
      print('BODY: ${response.body}');

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al obtener asignaciones: '
          '${response.statusCode}. '
          '${response.body}',
        );
      }

      final datos = jsonDecode(response.body);

      if (datos is! List) {
        throw ErrorServidorException(
          'El servidor devolvio una respuesta invalida.',
        );
      }

      return datos
          .map(
            (json) => AsignacionTecnicoProductor.fromJson(
              json as Map<String, dynamic>,
            ),
          )
          .toList();
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<dynamic> obtenerProductores() async {
    final token = await _sharedPreferences.obtenerToken();

    if (token == null || token.isEmpty) {
      throw Exception('No existe un token de autenticacion.');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/productores/lista'),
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
        'Error al obtener productores. '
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

  Future<List<Map<String, dynamic>>> obtenerTecnicos() async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      final response = await http
          .get(
            Uri.parse('$baseUrl/social/tecnicos'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      print('========== OBTENER TECNICOS ==========');
      print('STATUS: ${response.statusCode}');
      print('BODY: ${response.body}');
      print('=======================================');

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al obtener tecnicos: '
          '${response.statusCode}. '
          '${response.body}',
        );
      }

      final datos = jsonDecode(response.body);

      if (datos is! List) {
        throw ErrorServidorException(
          'El servidor devolvio una respuesta invalida.',
        );
      }

      final tecnicos = datos
          .whereType<Map<String, dynamic>>()
          .where(
            (tecnico) =>
                tecnico['rol']?.toString() == 'tecnico_campo' &&
                tecnico['activo'] == true,
          )
          .toList();

      print('Total tecnicos: ${tecnicos.length}');

      return tecnicos;
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<dynamic> obtenerInvestigadores() async {
    final response = await http.get(
      Uri.parse('$baseUrl/social/investigadores'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    );

    print('========== OBTENER INVESTIGADORES ==========');
    print('STATUS: ${response.statusCode}');
    print('BODY: ${response.body}');

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Error al obtener investigadores. '
        'Status: ${response.statusCode}. '
        'Respuesta: ${response.body}',
      );
    }

    return jsonDecode(response.body);
  }

  Future<dynamic> obtenerInvestigadoresDisponibles() async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      final response = await http
          .get(
            Uri.parse(
              '$baseUrl/core/organizaciones/investigadores-disponibles',
            ),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      print('========== INVESTIGADORES DISPONIBLES ==========');
      print('STATUS: ${response.statusCode}');
      print('BODY: ${response.body}');
      print('===============================================');

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al obtener investigadores disponibles: '
          '${response.statusCode}. '
          '${response.body}',
        );
      }

      try {
        return jsonDecode(response.body);
      } catch (e) {
        throw ErrorServidorException(
          'El servidor respondio correctamente, '
          'pero la respuesta no es JSON valido: ${response.body}',
        );
      }
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<void> eliminarInvestigador(String investigadorId) async {
    final token = await _sharedPreferences.obtenerToken();

    final response = await http
        .delete(
          Uri.parse(
            '$baseUrl/social/investigadores/${Uri.encodeComponent(investigadorId)}',
          ),
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 204) {
      throw Exception(
        'Error al eliminar investigador '
        '(${response.statusCode}): ${response.body}',
      );
    }
  }

  Future<List<String>> obtenerProductoresAsignadosATecnico(
    String tecnicoCampoId,
  ) async {
    final token = await _sharedPreferences.obtenerToken();

    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticacion.');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/social/tecnico-productor/tecnico/$tecnicoCampoId'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ErrorServidorException(
        'Error al obtener productores asignados: '
        '${response.statusCode}. ${response.body}',
      );
    }

    final data = jsonDecode(response.body);

    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map((item) => item['productor_id']?.toString())
          .whereType<String>()
          .toList();
    }

    if (data is Map<String, dynamic>) {
      return [data['productor_id']?.toString()].whereType<String>().toList();
    }

    return [];
  }

  Future<dynamic> obtenerOrganizaciones() async {
    final response = await http.get(
      Uri.parse('$baseUrl/core/organizaciones'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    );

    print('========== OBTENER ORGANIZACIONES ==========');
    print('STATUS: ${response.statusCode}');
    print('BODY: ${response.body}');

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Error al obtener organizaciones. '
        'Status: ${response.statusCode}. '
        'Respuesta: ${response.body}',
      );
    }

    return jsonDecode(response.body);
  }

  Future<dynamic> darDeAltaProductor(
    String userId,
    Map<String, dynamic> datos,
  ) async {
    final token = await _sharedPreferences.obtenerToken();

    if (token == null || token.isEmpty) {
      throw Exception('No existe un token de autenticacion.');
    }

    final response = await http.patch(
      Uri.parse('$baseUrl/productores/usuarios-visualizadores/$userId'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(datos),
    );
    print('========== ACTUALIZAR VISUALIZADOR A PRODUCTOR ==========');
    print('USER ID: $userId');
    print('DATOS: $datos');

    print('STATUS: ${response.statusCode}');
    print('BODY: ${response.body}');

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Error al actualizar el usuario a productor. '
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

  Future<List<UbicacionModel>> obtenerUbicaciones() async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      final response = await http
          .get(
            Uri.parse('$baseUrl/ubicaciones'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      print('========== OBTENER UBICACIONES ==========');
      print('STATUS: ${response.statusCode}');
      print('BODY: ${response.body}');
      print('==========================================');

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al obtener ubicaciones: '
          '${response.statusCode}. '
          '${response.body}',
        );
      }

      final data = jsonDecode(response.body);

      if (data is! Map<String, dynamic>) {
        throw ErrorServidorException(
          'El servidor devolvio una respuesta invalida.',
        );
      }

      final resultados = data['results'];

      if (resultados is! List) {
        throw ErrorServidorException(
          'El servidor no devolvio una lista de ubicaciones.',
        );
      }

      final ubicaciones = resultados
          .whereType<Map<String, dynamic>>()
          .map((json) => UbicacionModel.fromJson(json))
          .toList();

      print('Total ubicaciones: ${ubicaciones.length}');

      for (final ubicacion in ubicaciones) {
        print(
          '${ubicacion.id} - '
          '${ubicacion.nombre} - '
          '${ubicacion.tipoUbicacion} - '
          '${ubicacion.latitud}, '
          '${ubicacion.longitud}',
        );
      }

      return ubicaciones;
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<UbicacionModel> crearUbicacion({
    required String nombre,
    required String descripcion,
    required double latitud,
    required double longitud,
    required int municipioId,
    String tipoUbicacion = 'parcela',
    double altitudM = 50,
  }) async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      final datos = {
        'nombre': nombre,
        'tipo_ubicacion': tipoUbicacion,
        'descripcion': descripcion,
        'latitud': latitud,
        'longitud': longitud,
        'altitud_m': altitudM,
        'altitud_fuente': 'no_disponible',
        'precision_gps': 12,
        'municipio_id': municipioId,
        'sistema_referencia': 'WGS84',
        'fuente_captura_id': 1,
        'tags': ['parcela'],
      };

      print('========== CREAR UBICACION ==========');
      print('URL: $baseUrl/ubicaciones');
      print('DATOS ENVIADOS: ${jsonEncode(datos)}');

      final response = await http
          .post(
            Uri.parse('$baseUrl/ubicaciones'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(datos),
          )
          .timeout(const Duration(seconds: 10));

      print('STATUS: ${response.statusCode}');
      print('BODY: ${response.body}');
      print('=====================================');

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al crear ubicacion: '
          '${response.statusCode}. '
          '${response.body}',
        );
      }

      final respuesta = jsonDecode(response.body);

      if (respuesta is! Map<String, dynamic>) {
        throw ErrorServidorException(
          'El servidor devolvio una respuesta invalida al crear la ubicacion.',
        );
      }

      return UbicacionModel.fromJson(respuesta);
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<void> asignarUbicacionParcela({
    required String parcelaId,
    required String ubicacionId,
  }) async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      final uri = Uri.parse(
        '$baseUrl/parcelas/$parcelaId/ubicacion',
      ).replace(queryParameters: {'ubicacion_id': ubicacionId});

      print('========== ASIGNAR UBICACION A PARCELA ==========');
      print('URL: $uri');
      print('PARCELA ID: $parcelaId');
      print('UBICACION ID: $ubicacionId');

      final response = await http
          .put(
            uri,
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      print('STATUS: ${response.statusCode}');
      print('BODY: ${response.body}');
      print('==================================================');

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al asignar la ubicacion a la parcela: '
          '${response.statusCode}. '
          '${response.body}',
        );
      }
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<ComunidadModel> crearComunidad(ComunidadModel comunidad) async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      final response = await http
          .post(
            Uri.parse('$baseUrl/core/comunidades'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(comunidad.toJson()),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al registrar comunidad: '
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

      return ComunidadModel.fromJson(datos);
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<List<ComunidadModel>> obtenerComunidades() async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      final response = await http
          .get(
            Uri.parse('$baseUrl/core/comunidades'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al obtener comunidades: '
          '${response.statusCode}. '
          '${response.body}',
        );
      }

      final datos = jsonDecode(response.body);

      if (datos is! Map<String, dynamic>) {
        throw ErrorServidorException(
          'El servidor no devolvio una respuesta valida de comunidades.',
        );
      }

      final resultados = datos['results'];

      if (resultados is! List) {
        throw ErrorServidorException(
          'El servidor no devolvio la lista de comunidades.',
        );
      }

      return resultados
          .whereType<Map<String, dynamic>>()
          .map(ComunidadModel.fromJson)
          .toList();
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<ComunidadModel> obtenerComunidadPorId(String comunidadId) async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      final response = await http
          .get(
            Uri.parse('$baseUrl/core/comunidades/$comunidadId'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al obtener la comunidad: '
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

      return ComunidadModel.fromJson(datos);
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<List<MunicipioModel>> obtenerMunicipiosComunidades() async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      final response = await http
          .get(
            Uri.parse('$baseUrl/core/comunidades/municipios'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al obtener municipios: '
          '${response.statusCode}. '
          '${response.body}',
        );
      }

      final datos = jsonDecode(response.body);

      if (datos is! List) {
        throw ErrorServidorException(
          'El servidor no devolvio una lista de municipios.',
        );
      }

      return datos
          .whereType<Map<String, dynamic>>()
          .map(MunicipioModel.fromJson)
          .toList();
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<List<String>> obtenerTiposComunidades() async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      final response = await http
          .get(
            Uri.parse('$baseUrl/core/comunidades/tipos'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al obtener tipos de comunidad: '
          '${response.statusCode}. '
          '${response.body}',
        );
      }

      final datos = jsonDecode(response.body);

      if (datos is! List) {
        throw ErrorServidorException(
          'El servidor no devolvio una lista de tipos de comunidad.',
        );
      }

      return datos.whereType<String>().toList();
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<GermoplasmaModel> crearGermoplasma(
    GermoplasmaModel germoplasma,
  ) async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      final response = await http
          .post(
            Uri.parse('$baseUrl/agro/germoplasma'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(germoplasma.toJson()),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al registrar germoplasma: '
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

      return GermoplasmaModel.fromJson(datos);
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<List<GermoplasmaModel>> obtenerGermoplasmas() async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      final response = await http
          .get(
            Uri.parse('$baseUrl/agro/germoplasma'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al obtener germoplasmas: '
          '${response.statusCode}. '
          '${response.body}',
        );
      }

      final datos = jsonDecode(response.body);

      if (datos is! List) {
        throw ErrorServidorException(
          'El servidor no devolvio una lista de germoplasmas.',
        );
      }

      return datos
          .whereType<Map<String, dynamic>>()
          .map(GermoplasmaModel.fromJson)
          .toList();
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<List<RazaMaizModel>> obtenerRazasMaiz() async {
    try {
      final token = await _sharedPreferences.obtenerToken();
      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      final response = await http
          .get(
            Uri.parse('$baseUrl/agro/raza_maiz'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al obtener razas del maiz: '
          '${response.statusCode}. ${response.body}',
        );
      }

      final datos = jsonDecode(response.body);
      final dynamic lista = datos is Map<String, dynamic>
          ? datos['resultados']
          : datos;

      if (lista is! List) {
        throw ErrorServidorException(
          'El servidor no devolvio una lista valida de razas del maiz.',
        );
      }

      return lista
          .whereType<Map<String, dynamic>>()
          .map(RazaMaizModel.fromJson)
          .where((raza) => raza.id > 0 && raza.nombre.isNotEmpty)
          .toList();
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<List<ColorGranoModel>> obtenerColoresGrano() async {
    try {
      final token = await _sharedPreferences.obtenerToken();
      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }
      final response = await http
          .get(
            Uri.parse('$baseUrl/agro/color_grano'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al obtener colores del grano: ${response.statusCode}. ${response.body}',
        );
      }
      final datos = jsonDecode(response.body);
      final dynamic lista = datos is Map<String, dynamic>
          ? datos['resultados']
          : datos;
      if (lista is! List)
        throw ErrorServidorException(
          'El servidor no devolvio una lista valida de colores del grano.',
        );
      return lista
          .whereType<Map<String, dynamic>>()
          .map(ColorGranoModel.fromJson)
          .where((item) => item.id > 0 && item.nombre.isNotEmpty)
          .toList();
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<List<EstadoConservacionModel>> obtenerEstadosConservacion() async {
    try {
      final token = await _sharedPreferences.obtenerToken();
      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }
      final response = await http
          .get(
            Uri.parse('$baseUrl/agro/estado_conservacion'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al obtener estados de conservacion: ${response.statusCode}. ${response.body}',
        );
      }
      final datos = jsonDecode(response.body);
      final dynamic lista = datos is Map<String, dynamic>
          ? datos['resultados']
          : datos;
      if (lista is! List)
        throw ErrorServidorException(
          'El servidor no devolvio una lista valida de estados de conservacion.',
        );
      return lista
          .whereType<Map<String, dynamic>>()
          .map(EstadoConservacionModel.fromJson)
          .where((item) => item.id > 0 && item.nombre.isNotEmpty)
          .toList();
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<void> eliminarUbicacion(String ubicacionId) async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      final response = await http
          .delete(
            Uri.parse('$baseUrl/ubicaciones/$ubicacionId'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al eliminar ubicacion: '
          '${response.statusCode}. '
          '${response.body}',
        );
      }
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<MuestraNutrimentalModel> crearMuestraNutrimental(
    MuestraNutrimentalModel muestra,
  ) async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      final response = await http
          .post(
            Uri.parse('$baseUrl/fenotipo/muestras-nutrimentales'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(muestra.toJson()),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al registrar la muestra nutrimental: '
          '${response.statusCode}. ${response.body}',
        );
      }

      final datos = jsonDecode(response.body);

      if (datos is! Map<String, dynamic>) {
        throw ErrorServidorException(
          'El servidor devolvio una respuesta invalida.',
        );
      }

      return MuestraNutrimentalModel.fromJson(datos);
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<List<MuestraNutrimentalModel>> obtenerMuestrasNutrimentales() async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      final response = await http
          .get(
            Uri.parse('$baseUrl/fenotipo/muestras-nutrimentales'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al obtener las muestras nutrimentales: '
          '${response.statusCode}. ${response.body}',
        );
      }

      final datos = jsonDecode(response.body);

      if (datos is! List) {
        throw ErrorServidorException(
          'El servidor no devolvio una lista de muestras nutrimentales.',
        );
      }

      return datos
          .whereType<Map<String, dynamic>>()
          .map(MuestraNutrimentalModel.fromJson)
          .toList();
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<CaracterizacionMaizModel> crearCaracterizacionMaiz(
    CaracterizacionMaizModel caracterizacion,
  ) async {
    final token = await _sharedPreferences.obtenerToken();

    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticacion.');
    }

    final uri = Uri.parse('$baseUrl/fenotipo/caracterizaciones');

    try {
      print('[MAIZ] Iniciando registro');
      print('[MAIZ] Host: ${uri.host}');
      print('[MAIZ] Ruta: ${uri.path}');

      final response = await http
          .post(
            uri,
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(caracterizacion.toJson()),
          )
          .timeout(const Duration(seconds: 30));

      print('[MAIZ] HTTP: ${response.statusCode}');

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al registrar caracterizacion '
          '(${response.statusCode}): '
          '${utf8.decode(response.bodyBytes)}',
        );
      }

      if (response.bodyBytes.isEmpty) {
        throw ErrorServidorException(
          'El servidor respondio correctamente, '
          'pero no devolvio el ID del registro. '
          'Verifica el servidor antes de reintentar.',
        );
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));

      if (decoded is! Map) {
        throw ErrorServidorException('Respuesta de caracterizacion invalida.');
      }

      final data = decoded['data'] is Map ? decoded['data'] : decoded;

      final resultado = CaracterizacionMaizModel.fromJson(
        Map<String, dynamic>.from(data),
      );

      if (resultado.id == null || resultado.id!.trim().isEmpty) {
        throw ErrorServidorException(
          'El servidor respondio correctamente, '
          'pero no se obtuvo el ID de caracterizacion. '
          'Verifica el registro antes de reintentar.',
        );
      }

      print('[MAIZ] Registro confirmado: ${resultado.id}');

      return resultado;
    } on HandshakeException catch (e) {
      print('[MAIZ] Error HTTPS: $e');
      rethrow;
    } on SocketException catch (e) {
      print('[MAIZ] Error de red: $e');
      rethrow;
    } on TimeoutException catch (e) {
      print('[MAIZ] Tiempo agotado: $e');
      rethrow;
    } catch (e) {
      print('[MAIZ] Error al registrar: $e');
      rethrow;
    }
  }

  Future<List<CaracterizacionMaizModel>> obtenerCaracterizacionesMaiz({
    String? parcelaId,
    String? germoplasmaId,
  }) async {
    final token = await _sharedPreferences.obtenerToken();
    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticacion.');
    }
    final filtros = <String, String>{};
    if (parcelaId != null && parcelaId.trim().isNotEmpty) {
      filtros['parcela_id'] = parcelaId.trim();
    }
    if (germoplasmaId != null && germoplasmaId.trim().isNotEmpty) {
      filtros['germoplasma_id'] = germoplasmaId.trim();
    }
    final uri = Uri.parse(
      '$baseUrl/fenotipo/caracterizaciones',
    ).replace(queryParameters: filtros.isEmpty ? null : filtros);
    try {
      final response = await http
          .get(
            uri,
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 30));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al obtener caracterizaciones: ${response.statusCode}. ${response.body}',
        );
      }
      final datos = jsonDecode(utf8.decode(response.bodyBytes));
      final dynamic lista = datos is List
          ? datos
          : datos is Map
          ? (datos['results'] ?? datos['items'] ?? datos['data'])
          : null;
      if (lista is! List) {
        throw ErrorServidorException(
          'El servidor no devolvio una lista de caracterizaciones.',
        );
      }
      return lista
          .map(
            (item) => CaracterizacionMaizModel.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList();
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexion con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondio a tiempo.');
    }
  }

  Future<void> eliminarCaracterizacionMaiz(String mongoId) async {
    if (mongoId.trim().isEmpty) {
      throw ErrorServidorException('El registro no tiene ID del servidor.');
    }
    final token = await _sharedPreferences.obtenerToken();
    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticacion.');
    }
    try {
      final response = await http
          .delete(
            Uri.parse(
              '$baseUrl/fenotipo/caracterizaciones/${Uri.encodeComponent(mongoId)}',
            ),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'No se pudo eliminar la caracterización (${response.statusCode}): ${utf8.decode(response.bodyBytes)}',
        );
      }
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexión con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondió a tiempo.');
    }
  }

  Future<void> actualizarCaracterizacionMaiz(
    String mongoId,
    CaracterizacionMaizModel cambios,
  ) async {
    if (mongoId.trim().isEmpty) {
      throw ErrorServidorException('El registro no tiene ID del servidor.');
    }
    final token = await _sharedPreferences.obtenerToken();
    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticacion.');
    }

    final datos = cambios.toJson();
    final cuerpo = <String, dynamic>{
      'planta': datos['planta'],
      'mazorca': datos['mazorca'],
      'grano': datos['grano'],
      'observaciones_generales': datos['observaciones_generales'],
    };
    try {
      final response = await http
          .patch(
            Uri.parse(
              '$baseUrl/fenotipo/caracterizaciones/${Uri.encodeComponent(mongoId)}',
            ),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(cuerpo),
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'No se pudo actualizar la caracterización (${response.statusCode}): ${utf8.decode(response.bodyBytes)}',
        );
      }
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexión con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondió a tiempo.');
    }
  }

  Future<InformacionAgronomicaModel> crearInformacionAgronomica(
    InformacionAgronomicaModel informacion,
  ) async {
    final token = await _sharedPreferences.obtenerToken();
    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticacion.');
    }
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/fenotipo/informacion-agronomica'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(informacion.toJson()),
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al registrar información agronómica: '
          '${response.statusCode}. ${utf8.decode(response.bodyBytes)}',
        );
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw ErrorServidorException('Respuesta de creación inválida.');
      }
      final data = decoded['data'] ?? decoded['result'] ?? decoded;
      if (data is! Map<String, dynamic>) {
        throw ErrorServidorException(
          'Registro creado, pero la respuesta no contiene un objeto válido.',
        );
      }
      return InformacionAgronomicaModel.fromJson(data);
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexión con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondió a tiempo.');
    }
  }

  Future<List<InformacionAgronomicaModel>> obtenerInformacionAgronomica({
    String? parcelaId,
    String? variable,
    String? ciclo,
  }) async {
    final token = await _sharedPreferences.obtenerToken();
    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticacion.');
    }
    final params = <String, String>{};
    if (parcelaId != null && parcelaId.isNotEmpty)
      params['parcela_id'] = parcelaId;
    if (variable != null && variable.isNotEmpty) params['variable'] = variable;
    if (ciclo != null && ciclo.isNotEmpty) params['ciclo'] = ciclo;
    final uri = Uri.parse(
      '$baseUrl/fenotipo/informacion-agronomica',
    ).replace(queryParameters: params.isEmpty ? null : params);
    try {
      final response = await http
          .get(
            uri,
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al listar información agronómica: '
          '${response.statusCode}. ${utf8.decode(response.bodyBytes)}',
        );
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final dynamic registros = decoded is List
          ? decoded
          : decoded is Map
          ? (decoded['results'] ?? decoded['items'] ?? decoded['data'])
          : null;
      if (registros is! List) {
        throw ErrorServidorException(
          'El servidor no devolvió una lista de información agronómica.',
        );
      }
      return registros
          .whereType<Map<String, dynamic>>()
          .map(InformacionAgronomicaModel.fromJson)
          .toList();
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexión con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondió a tiempo.');
    }
  }

  Future<List<Map<String, dynamic>>> obtenerEtapasFenologicas() async {
    final token = await _sharedPreferences.obtenerToken();
    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticación.');
    }
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/fenotipo/etapas-fenologicas'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al obtener etapas fenológicas: ${response.statusCode}. '
          '${utf8.decode(response.bodyBytes)}',
        );
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final dynamic data = decoded is List
          ? decoded
          : decoded is Map
          ? (decoded['data'] ?? decoded['results'] ?? decoded['items'])
          : null;
      if (data is! List) {
        throw ErrorServidorException(
          'El servidor no devolvió una lista de etapas fenológicas.',
        );
      }
      return data.map<Map<String, dynamic>>((item) {
        if (item is! Map) {
          throw ErrorServidorException('Etapa fenológica inválida.');
        }
        final id = item['id'] is int
            ? item['id'] as int
            : int.tryParse(item['id'].toString());
        if (id == null || item['nombre'] == null) {
          throw ErrorServidorException(
            'Etapa fenológica sin ID o nombre válido.',
          );
        }
        return {
          'id': id,
          'codigo': item['codigo']?.toString() ?? '',
          'nombre': item['nombre'].toString(),
          'descripcion': item['descripcion']?.toString() ?? '',
        };
      }).toList();
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexión con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondió a tiempo.');
    }
  }

  Future<void> actualizarInformacionAgronomica(
    String mongoId, {
    required String valor,
    String? unidad,
    required String fecha,
    String? metodoMedicion,
    String? responsable,
    String? ciclo,
    int? etapaFenologicaId,
  }) async {
    if (mongoId.trim().isEmpty) {
      throw ErrorServidorException('El registro no tiene un ID válido.');
    }

    final token = await _sharedPreferences.obtenerToken();

    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticación.');
    }

    try {
      final response = await http
          .patch(
            Uri.parse(
              '$baseUrl/fenotipo/informacion-agronomica/${Uri.encodeComponent(mongoId)}',
            ),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'valor': valor,
              'unidad': unidad,
              'fecha': fecha,
              'metodo_medicion': metodoMedicion,
              'responsable': responsable,
              'ciclo': ciclo,
              'etapa_fenologica_id': etapaFenologicaId,
            }),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'No se pudo actualizar la información agronómica '
          '(${response.statusCode}): ${utf8.decode(response.bodyBytes)}',
        );
      }
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexión con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondió a tiempo.');
    }
  }

  Future<void> eliminarInformacionAgronomica(String mongoId) async {
    if (mongoId.trim().isEmpty) {
      throw ErrorServidorException('El registro no tiene un ID válido.');
    }

    final token = await _sharedPreferences.obtenerToken();

    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticación.');
    }

    try {
      final response = await http
          .delete(
            Uri.parse(
              '$baseUrl/fenotipo/informacion-agronomica/${Uri.encodeComponent(mongoId)}',
            ),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'No se pudo eliminar la información agronómica '
          '(${response.statusCode}): ${utf8.decode(response.bodyBytes)}',
        );
      }
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexión con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondió a tiempo.');
    }
  }

  Future<InformacionAmbientalModel> crearInformacionAmbiental(
    InformacionAmbientalModel informacion,
  ) async {
    final token = await _sharedPreferences.obtenerToken();
    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticación.');
    }
    if (informacion.mediciones.isEmpty) {
      throw ArgumentError('Agrega al menos una medición ambiental.');
    }
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/fenotipo/informacion-ambiental'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(informacion.toJson()),
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al crear información ambiental (${response.statusCode}): '
          '${utf8.decode(response.bodyBytes)}',
        );
      }
      if (response.bodyBytes.isEmpty) return informacion;
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map) {
        final data = decoded['data'] ?? decoded['result'] ?? decoded;
        if (data is Map && data.containsKey('parcela_id')) {
          return InformacionAmbientalModel.fromJson(
            Map<String, dynamic>.from(data),
          );
        }
      }
      return informacion;
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexión con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondió a tiempo.');
    }
  }

  Future<List<InformacionAmbientalModel>> obtenerInformacionAmbiental({
    String? parcelaId,
    String? fecha,
    String? fuenteDatos,
  }) async {
    final token = await _sharedPreferences.obtenerToken();
    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticación.');
    }
    final params = <String, String>{};
    if (parcelaId != null && parcelaId.trim().isNotEmpty) {
      params['parcela_id'] = parcelaId.trim();
    }
    if (fecha != null && fecha.trim().isNotEmpty) {
      params['fecha'] = fecha.trim();
    }
    if (fuenteDatos != null && fuenteDatos.trim().isNotEmpty) {
      params['fuente_datos'] = fuenteDatos.trim();
    }
    final uri = Uri.parse(
      '$baseUrl/fenotipo/informacion-ambiental',
    ).replace(queryParameters: params.isEmpty ? null : params);
    try {
      final response = await http
          .get(
            uri,
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al consultar información ambiental (${response.statusCode}): '
          '${utf8.decode(response.bodyBytes)}',
        );
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final dynamic registros = decoded is List
          ? decoded
          : decoded is Map
          ? (decoded['results'] ?? decoded['items'] ?? decoded['data'])
          : null;
      if (registros is! List) {
        throw ErrorServidorException(
          'La respuesta no contiene una lista de registros ambientales.',
        );
      }
      return registros
          .whereType<Map>()
          .map(
            (e) => InformacionAmbientalModel.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList();
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexión con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondió a tiempo.');
    }
  }

  Future<void> actualizarInformacionAmbiental(
    String mongoId,
    InformacionAmbientalModel informacion,
  ) async {
    final token = await _sharedPreferences.obtenerToken();
    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticación.');
    }
    if (mongoId.trim().isEmpty)
      throw ArgumentError('El identificador MongoDB es obligatorio.');
    if (informacion.mediciones.isEmpty)
      throw ArgumentError('Agrega al menos una medición.');
    final uri = Uri.parse(
      '$baseUrl/fenotipo/informacion-ambiental/${Uri.encodeComponent(mongoId)}',
    );
    final body = informacion.toJson()..remove('parcela_id');
    try {
      final response = await http
          .patch(
            uri,
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al actualizar información ambiental (${response.statusCode}): ${utf8.decode(response.bodyBytes)}',
        );
      }
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexión con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondió a tiempo.');
    }
  }

  Future<void> eliminarInformacionAmbiental(String mongoId) async {
    final token = await _sharedPreferences.obtenerToken();
    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticación.');
    }
    if (mongoId.trim().isEmpty)
      throw ArgumentError('El identificador MongoDB es obligatorio.');
    final uri = Uri.parse(
      '$baseUrl/fenotipo/informacion-ambiental/${Uri.encodeComponent(mongoId)}',
    );
    try {
      final response = await http
          .delete(
            uri,
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ErrorServidorException(
          'Error al eliminar información ambiental (${response.statusCode}): ${utf8.decode(response.bodyBytes)}',
        );
      }
    } on SocketException {
      throw ServidorNoDisponibleException('No hay conexión con el servidor.');
    } on TimeoutException {
      throw ServidorNoDisponibleException('El servidor no respondió a tiempo.');
    }
  }

  Future<void> crearHistorialTemporal(HistorialTemporalModel historial) async {
    final token = await _sharedPreferences.obtenerToken();

    if (token == null || token.isEmpty) {
      throw Exception('No se encontró el token de autenticación.');
    }

    final url = Uri.parse('$baseUrl/fenotipo/historial-temporal');

    final response = await http
        .post(
          url,
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(historial.toJson()),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(
        'Error al crear historial (${response.statusCode}): '
        '${response.body}',
      );
    }
  }

  Future<List<HistorialTemporalModel>> obtenerHistorialTemporal({
    required String parcelaId,
    String? fechaDesde,
    String? fechaHasta,
    String? tipoEvento,
    String? moduloOrigen,
  }) async {
    final token = await _sharedPreferences.obtenerToken();

    if (token == null || token.isEmpty) {
      throw Exception('No se encontró el token de autenticación.');
    }

    final parametros = <String, String>{
      'parcela_id': parcelaId,
      if (fechaDesde != null) 'fecha_desde': fechaDesde,
      if (fechaHasta != null) 'fecha_hasta': fechaHasta,
      if (tipoEvento != null) 'tipo_evento': tipoEvento,
      if (moduloOrigen != null) 'modulo_origen': moduloOrigen,
    };

    final url = Uri.parse(
      '$baseUrl/fenotipo/historial-temporal',
    ).replace(queryParameters: parametros);

    final response = await http
        .get(
          url,
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw Exception(
        'Error al consultar historial (${response.statusCode}): '
        '${response.body}',
      );
    }

    final resultado = jsonDecode(utf8.decode(response.bodyBytes));

    final List<dynamic> registros;
    if (resultado is List) {
      registros = resultado;
    } else if (resultado is Map && resultado['items'] is List) {
      registros = resultado['items'] as List<dynamic>;
    } else if (resultado is Map && resultado['resultados'] is List) {
      registros = resultado['resultados'] as List<dynamic>;
    } else {
      throw const FormatException(
        'Formato de respuesta de historial no reconocido.',
      );
    }

    return registros
        .map(
          (item) => HistorialTemporalModel.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  Future<void> actualizarHistorialTemporal(
    String mongoId,
    HistorialTemporalModel historial,
  ) async {
    final token = await _sharedPreferences.obtenerToken();

    if (token == null || token.isEmpty) {
      throw Exception('No hay una sesión válida.');
    }

    final datos = Map<String, dynamic>.from(historial.toJson());

    datos.remove('parcela_id');

    final response = await http
        .patch(
          Uri.parse(
            '$baseUrl/fenotipo/historial-temporal/'
            '${Uri.encodeComponent(mongoId)}',
          ),
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          body: jsonEncode(datos),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Error al actualizar historial '
        '(${response.statusCode}): ${response.body}',
      );
    }
  }

  Future<void> eliminarHistorialTemporal(String mongoId) async {
    final token = await _sharedPreferences.obtenerToken();

    if (token == null || token.isEmpty) {
      throw Exception('No hay una sesión válida.');
    }

    final response = await http
        .delete(
          Uri.parse(
            '$baseUrl/fenotipo/historial-temporal/'
            '${Uri.encodeComponent(mongoId)}',
          ),
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Error al eliminar historial '
        '(${response.statusCode}): ${response.body}',
      );
    }
  }

  Future<ObservacionFenologicaModel> crearObservacionFenologica(
    ObservacionFenologicaModel observacion,
  ) async {
    final token = await _sharedPreferences.obtenerToken();

    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticación.');
    }

    final response = await http
        .post(
          Uri.parse('$baseUrl/fenotipo/observaciones-fenologicas'),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode(observacion.toJson()),
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ErrorServidorException(
        'Error al crear observación '
        '(${response.statusCode}): '
        '${utf8.decode(response.bodyBytes)}',
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));

    if (decoded is! Map) {
      throw ErrorServidorException('Respuesta de observación inválida.');
    }

    final data = decoded['data'] is Map ? decoded['data'] : decoded;

    return ObservacionFenologicaModel.fromJson(Map<String, dynamic>.from(data));
  }

  Future<List<ObservacionFenologicaModel>> obtenerObservacionesFenologicas({
    String? parcelaId,
    String? germoplasmaId,
    int? etapaFenologicaId,
  }) async {
    final token = await _sharedPreferences.obtenerToken();

    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticación.');
    }

    final query = <String, String>{};

    if (parcelaId != null && parcelaId.isNotEmpty) {
      query['parcela_id'] = parcelaId;
    }

    if (germoplasmaId != null && germoplasmaId.isNotEmpty) {
      query['germoplasma_id'] = germoplasmaId;
    }

    if (etapaFenologicaId != null) {
      query['etapa_fenologica_id'] = '$etapaFenologicaId';
    }

    final uri = Uri.parse(
      '$baseUrl/fenotipo/observaciones-fenologicas',
    ).replace(queryParameters: query.isEmpty ? null : query);

    final response = await http
        .get(
          uri,
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ErrorServidorException(
        'Error al listar observaciones '
        '(${response.statusCode}): '
        '${utf8.decode(response.bodyBytes)}',
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));

    final dynamic items = decoded is List
        ? decoded
        : decoded is Map
        ? (decoded['results'] ??
              decoded['resultados'] ??
              decoded['data'] ??
              decoded['items'])
        : null;

    if (items is! List) {
      throw ErrorServidorException(
        'El servidor no devolvió una lista de observaciones.',
      );
    }

    return items
        .whereType<Map>()
        .map(
          (e) =>
              ObservacionFenologicaModel.fromJson(Map<String, dynamic>.from(e)),
        )
        .toList();
  }

  Future<ObservacionFenologicaModel> actualizarObservacionFenologica(
    String mongoId,
    Map<String, dynamic> cambios,
  ) async {
    final token = await _sharedPreferences.obtenerToken();

    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticación.');
    }

    final response = await http
        .patch(
          Uri.parse(
            '$baseUrl/fenotipo/observaciones-fenologicas/'
            '${Uri.encodeComponent(mongoId)}',
          ),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode(cambios),
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ErrorServidorException(
        'Error al actualizar observación '
        '(${response.statusCode}): '
        '${utf8.decode(response.bodyBytes)}',
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));

    if (decoded is! Map) {
      throw ErrorServidorException('Respuesta inválida al actualizar.');
    }

    final data = decoded['data'] is Map ? decoded['data'] : decoded;

    return ObservacionFenologicaModel.fromJson(Map<String, dynamic>.from(data));
  }

  Future<void> eliminarObservacionFenologica(String mongoId) async {
    final token = await _sharedPreferences.obtenerToken();

    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticación.');
    }

    final response = await http
        .delete(
          Uri.parse(
            '$baseUrl/fenotipo/observaciones-fenologicas/'
            '${Uri.encodeComponent(mongoId)}',
          ),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ErrorServidorException(
        'Error al eliminar observación '
        '(${response.statusCode}): '
        '${utf8.decode(response.bodyBytes)}',
      );
    }
  }

  Future<Map<String, String>> _headersConsentimiento({
    bool json = false,
  }) async {
    final token = await _sharedPreferences.obtenerToken();
    if (token == null || token.isEmpty) {
      throw ErrorServidorException('No existe un token de autenticacion.');
    }
    return {
      'Accept': 'application/json',
      if (json) 'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  String _detalleErrorConsentimiento(http.Response response) {
    final cuerpo = utf8.decode(response.bodyBytes);
    try {
      final datos = jsonDecode(cuerpo);
      if (datos is Map) {
        final detalle = datos['detail'] ?? datos['message'] ?? datos['error'];
        if (detalle != null) return detalle.toString();
      }
    } catch (_) {}
    return cuerpo.isEmpty ? 'Error HTTP ${response.statusCode}' : cuerpo;
  }

  Future<List<Map<String, dynamic>>> obtenerConsentimientos({
    String? productorId,
  }) async {
    final uri = Uri.parse('$baseUrl/social/consentimiento').replace(
      queryParameters: productorId == null || productorId.isEmpty
          ? null
          : {'productor_id': productorId},
    );
    final response = await http
        .get(uri, headers: await _headersConsentimiento())
        .timeout(const Duration(seconds: 25));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ErrorServidorException(
        'No se pudieron consultar los consentimientos '
        '(${response.statusCode}): ${_detalleErrorConsentimiento(response)}',
      );
    }
    dynamic datos = jsonDecode(utf8.decode(response.bodyBytes));
    if (datos is Map) {
      datos =
          datos['results'] ??
          datos['data'] ??
          datos['items'] ??
          datos['consentimientos'];
    }
    if (datos is! List) {
      throw ErrorServidorException(
        'El servidor no devolvio una lista de consentimientos.',
      );
    }
    return datos
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<void> crearConsentimiento(Map<String, dynamic> datos) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/social/consentimiento'),
          headers: await _headersConsentimiento(json: true),
          body: jsonEncode(datos),
        )
        .timeout(const Duration(seconds: 25));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ErrorServidorException(
        'No se pudo registrar el consentimiento '
        '(${response.statusCode}): ${_detalleErrorConsentimiento(response)}',
      );
    }
  }

  Future<void> actualizarConsentimiento(
    int id,
    Map<String, dynamic> datos,
  ) async {
    final response = await http
        .patch(
          Uri.parse('$baseUrl/social/consentimiento/$id'),
          headers: await _headersConsentimiento(json: true),
          body: jsonEncode(datos),
        )
        .timeout(const Duration(seconds: 25));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ErrorServidorException(
        'No se pudo actualizar el consentimiento '
        '(${response.statusCode}): ${_detalleErrorConsentimiento(response)}',
      );
    }
  }

  Future<void> eliminarConsentimiento(int id) async {
    final response = await http
        .delete(
          Uri.parse('$baseUrl/social/consentimiento/$id'),
          headers: await _headersConsentimiento(),
        )
        .timeout(const Duration(seconds: 25));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ErrorServidorException(
        'No se pudo eliminar el consentimiento '
        '(${response.statusCode}): ${_detalleErrorConsentimiento(response)}',
      );
    }
  }
}
