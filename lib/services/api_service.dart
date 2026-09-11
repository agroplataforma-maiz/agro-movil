import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/usuario_model.dart';
import '../services/shared_preferences_service.dart';
import 'dart:async';
import 'dart:io';
import 'package:http_parser/http_parser.dart';
import 'package:agromaiz/models/imagen_parcela_model.dart';
import '../models/productor_model.dart';
import '../models/parcela_model.dart';
import 'package:agromaiz/models/tecnico-productor_model.dart';
import 'package:agromaiz/models/investigador_model.dart';
import 'package:agromaiz/models/tecnico_model.dart';
import 'package:agromaiz/models/asignaciones_tecnico_model.dart';
import 'package:agromaiz/models/organizacion_model.dart';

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
  static const String
  baseUrl = //'https://agro-frontend-prueba-tau.vercel.app/';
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
    required String productorId,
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

      final datosEnviar = {
        'nombre': nombre,
        'superficie_ha': superficieHa,
        'sistema_manejo_id': sistemaManejoId,
        'tenencia': tenencia,
        'topografia': topografia,
        'productor_id': productorId,
        'ubicacion_id': ubicacionId,
        'poligono': poligono,
        'densidad_plantas_ha': densidadPlantasHa,
        'observaciones_sitio': observacionesSitio,
      };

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
    final response = await http.get(
      Uri.parse('$baseUrl/parcelas'),
      headers: {'Content-Type': 'application/json'},
    );

    print('===== OBTENER PARCELAS =====');
    print('Status: ${response.statusCode}');
    print('Body: ${response.body}');

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      print('Data decodificada: $data');
      print('Cantidad de resultados: ${data['results']?.length}');

      final List resultados = data['results'] ?? [];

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

  Future<Map<String, dynamic>> crearOrganizacion(
    Organizacion organizacion,
  ) async {
    try {
      final token = await _sharedPreferences.obtenerToken();

      if (token == null || token.isEmpty) {
        throw ErrorServidorException('No existe un token de autenticacion.');
      }

      print('========== JSON ORGANIZACION ==========');
      print(jsonEncode(organizacion.toJson()));
      print('=======================================');

      final response = await http
          .post(
            Uri.parse('$baseUrl/core/organizaciones'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(organizacion.toJson()),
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
}
