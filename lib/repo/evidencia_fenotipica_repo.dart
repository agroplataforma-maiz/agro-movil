import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:Agromaiz/services/api_service.dart';
import 'package:Agromaiz/services/almacenamiento_imagen_service.dart';
import 'package:Agromaiz/services/consulta_offline_service.dart';
import 'package:Agromaiz/services/shared_preferences_service.dart';

class EvidenciaFenotipicaCapturada {
  final File archivo;
  final String seccion;
  final String? caracteristica;
  final String? subtipo;
  final String? descripcion;
  final String? notas;
  final DateTime fechaCaptura;
  final double? latitud;
  final double? longitud;
  final String? registroCampo;
  final String? campoOrigen;

  const EvidenciaFenotipicaCapturada({
    required this.archivo,
    required this.seccion,
    required this.fechaCaptura,
    this.caracteristica,
    this.subtipo,
    this.descripcion,
    this.notas,
    this.latitud,
    this.longitud,
    this.registroCampo,
    this.campoOrigen,
  });
}

class EvidenciaFenotipicaRepo {
  static const String _tabla = 'evidencias_fenotipicas_local';
  final AlmacenamientoImagenService _almacenamiento =
      AlmacenamientoImagenService();
  final SharedPreferencesService _preferencias = SharedPreferencesService();

  Future<T> _conBase<T>(Future<T> Function(Database) accion, T respaldo) =>
      ConsultaOffline.conBase<T>(accion, respaldo);

  Future<void> _asegurarTabla(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_tabla (
        clave TEXT PRIMARY KEY,
        usuario_id TEXT NOT NULL,
        ficha TEXT NOT NULL,
        registro_local_clave TEXT,
        caracterizacion_id TEXT,
        ruta_archivo TEXT NOT NULL,
        seccion TEXT NOT NULL,
        caracteristica TEXT,
        tipo_medio TEXT NOT NULL,
        subtipo TEXT,
        descripcion TEXT,
        fecha_captura TEXT NOT NULL,
        latitud REAL,
        longitud REAL,
        notas TEXT,
        registro_campo TEXT,
        campo_origen TEXT,
        uuid_envio TEXT NOT NULL,
        fecha_registro TEXT NOT NULL,
        sincronizado INTEGER NOT NULL DEFAULT 0,
        ultimo_error TEXT
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_${_tabla}_usuario '
      'ON $_tabla(usuario_id, sincronizado)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_${_tabla}_ficha '
      'ON $_tabla(ficha, usuario_id)',
    );
  }

  String _uuid() {
    final datos = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    datos[6] = (datos[6] & 0x0f) | 0x40;
    datos[8] = (datos[8] & 0x3f) | 0x80;
    final texto = datos.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${texto.substring(0, 8)}-${texto.substring(8, 12)}-'
        '${texto.substring(12, 16)}-${texto.substring(16, 20)}-'
        '${texto.substring(20)}';
  }

  Future<File> _guardarArchivoPermanente(File archivo) async {
    if (!await archivo.exists()) {
      throw FileSystemException('No existe la fotografia', archivo.path);
    }
    final documentos = await getApplicationDocumentsDirectory();
    final carpeta = path.normalize(
      path.join(documentos.path, 'agromaiz', 'imagenes'),
    );
    final ruta = path.normalize(archivo.absolute.path);
    if (path.isWithin(carpeta, ruta)) return archivo;
    return _almacenamiento.guardarImagen(archivo);
  }

  Future<int> guardarFotografias({
    required String usuarioId,
    required String ficha,
    required List<EvidenciaFenotipicaCapturada> fotos,
    String? registroLocalClave,
    String? caracterizacionId,
  }) async {
    if (usuarioId.trim().isEmpty || ficha.trim().isEmpty) {
      throw ArgumentError('Se requiere usuario y ficha');
    }
    if ((registroLocalClave == null || registroLocalClave.trim().isEmpty) &&
        (caracterizacionId == null || caracterizacionId.trim().isEmpty)) {
      throw ArgumentError('La evidencia debe vincularse a una caracterizacion');
    }
    if (fotos.isEmpty) return 0;

    final filas = <Map<String, Object?>>[];
    final rutasCopiadas = <String>[];
    try {
      for (final foto in fotos) {
        final archivo = await _guardarArchivoPermanente(foto.archivo);
        if (archivo.absolute.path != foto.archivo.absolute.path) {
          rutasCopiadas.add(archivo.path);
        }
        final clave = _uuid();
        filas.add({
          'clave': clave,
          'usuario_id': usuarioId,
          'ficha': ficha,
          'registro_local_clave': registroLocalClave,
          'caracterizacion_id': caracterizacionId,
          'ruta_archivo': archivo.path,
          'seccion': foto.seccion.trim().toLowerCase(),
          'caracteristica': foto.caracteristica?.trim(),
          'tipo_medio': 'fotografia',
          'subtipo': foto.subtipo?.trim(),
          'descripcion': foto.descripcion?.trim(),
          'fecha_captura': foto.fechaCaptura.toUtc().toIso8601String(),
          'latitud': foto.latitud,
          'longitud': foto.longitud,
          'notas': foto.notas?.trim(),
          'registro_campo': foto.registroCampo?.trim(),
          'campo_origen': foto.campoOrigen?.trim(),
          'uuid_envio': _uuid(),
          'fecha_registro': DateTime.now().toUtc().toIso8601String(),
          'sincronizado': 0,
        });
      }
      return await _conBase<int>((db) async {
        await _asegurarTabla(db);
        return db.transaction<int>((txn) async {
          for (final fila in filas) {
            await txn.insert(
              _tabla,
              fila,
              conflictAlgorithm: ConflictAlgorithm.abort,
            );
          }
          return filas.length;
        });
      }, 0);
    } catch (_) {
      for (final ruta in rutasCopiadas) {
        try {
          final archivo = File(ruta);
          if (await archivo.exists()) await archivo.delete();
        } catch (_) {}
      }
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> obtenerEvidenciasLocales(
    String usuarioId, {
    String? ficha,
    String? caracterizacionId,
    bool soloPendientes = false,
  }) async {
    return _conBase<List<Map<String, dynamic>>>((db) async {
      await _asegurarTabla(db);
      final condiciones = <String>['usuario_id = ?'];
      final argumentos = <Object?>[usuarioId];
      if (ficha != null) {
        condiciones.add('ficha = ?');
        argumentos.add(ficha);
      }
      if (caracterizacionId != null) {
        condiciones.add('caracterizacion_id = ?');
        argumentos.add(caracterizacionId);
      }
      if (soloPendientes) condiciones.add('sincronizado = 0');
      final filas = await db.query(
        _tabla,
        where: condiciones.join(' AND '),
        whereArgs: argumentos,
        orderBy: 'fecha_registro DESC',
      );
      return filas.map((f) => Map<String, dynamic>.from(f)).toList();
    }, <Map<String, dynamic>>[]);
  }

  Future<List<Map<String, dynamic>>> obtenerPendientes(String usuarioId) =>
      obtenerEvidenciasLocales(usuarioId, soloPendientes: true);

  Future<int> contarPendientes(String usuarioId) async =>
      (await obtenerPendientes(usuarioId)).length;

  Future<void> vincularCaracterizacion({
    required String usuarioId,
    required String registroLocalClave,
    required String caracterizacionId,
  }) async {
    if (caracterizacionId.trim().isEmpty) {
      throw ArgumentError('El ID de caracterizacion no puede estar vacio');
    }
    await _conBase<void>((db) async {
      await _asegurarTabla(db);
      await db.update(
        _tabla,
        {'caracterizacion_id': caracterizacionId},
        where: 'usuario_id = ? AND registro_local_clave = ?',
        whereArgs: [usuarioId, registroLocalClave],
      );
    }, null);
  }

  Future<void> vincularEvidenciaPorClave({
    required String usuarioId,
    required String evidenciaClave,
    required String caracterizacionId,
  }) async {
    if (caracterizacionId.trim().isEmpty) {
      throw ArgumentError('Falta el ID remoto');
    }
    final cambios = await _conBase<int>((db) async {
      await _asegurarTabla(db);
      return db.update(
        _tabla,
        {'caracterizacion_id': caracterizacionId, 'ultimo_error': null},
        where: 'clave = ? AND usuario_id = ? AND sincronizado = 0',
        whereArgs: [evidenciaClave, usuarioId],
      );
    }, 0);
    if (cambios != 1) {
      throw StateError('No se encontro la fotografia pendiente');
    }
  }

  Future<String> _token() async {
    final token = await _preferencias.obtenerToken();
    if (token == null || token.trim().isEmpty) {
      throw StateError('No hay token de autenticacion');
    }
    return token;
  }

  Uri _uri(String recurso, [Map<String, String>? parametros]) {
    final base = ApiService.baseUrl.replaceFirst(RegExp(r'/+$'), '');
    return Uri.parse('$base$recurso').replace(queryParameters: parametros);
  }

  void _campoOpcional(Map<String, String> campos, String clave, Object? valor) {
    if (valor == null) return;
    final texto = valor.toString().trim();
    if (texto.isNotEmpty) campos[clave] = texto;
  }

  Future<void> _subirFila(Map<String, dynamic> fila) async {
    final id = (fila['caracterizacion_id'] ?? '').toString().trim();
    if (id.isEmpty) throw StateError('Falta el ID de caracterizacion remoto');
    final archivo = File(fila['ruta_archivo'].toString());
    if (!await archivo.exists()) {
      throw FileSystemException('No existe la fotografia', archivo.path);
    }

    final solicitud = http.MultipartRequest(
      'POST',
      _uri('/evidencias-fenotipicas/upload'),
    );
    solicitud.headers['Authorization'] = 'Bearer ${await _token()}';
    solicitud.headers['Accept'] = 'application/json';
    solicitud.fields['caracterizacion_id'] = id;
    solicitud.fields['tipo_medio'] = 'fotografia';
    _campoOpcional(solicitud.fields, 'seccion', fila['seccion']);
    _campoOpcional(solicitud.fields, 'caracteristica', fila['caracteristica']);
    _campoOpcional(solicitud.fields, 'subtipo', fila['subtipo']);
    _campoOpcional(solicitud.fields, 'descripcion', fila['descripcion']);
    _campoOpcional(solicitud.fields, 'fecha_captura', fila['fecha_captura']);
    _campoOpcional(solicitud.fields, 'latitud', fila['latitud']);
    _campoOpcional(solicitud.fields, 'longitud', fila['longitud']);
    _campoOpcional(solicitud.fields, 'notas', fila['notas']);
    _campoOpcional(solicitud.fields, 'registro_campo', fila['registro_campo']);
    _campoOpcional(solicitud.fields, 'campo_origen', fila['campo_origen']);
    _campoOpcional(solicitud.fields, 'uuid_envio', fila['uuid_envio']);

    final extension = path.extension(archivo.path).toLowerCase();
    final subtipo = extension == '.png'
        ? 'png'
        : extension == '.webp'
        ? 'webp'
        : 'jpeg';
    solicitud.files.add(
      await http.MultipartFile.fromPath(
        'archivo',
        archivo.path,
        contentType: MediaType('image', subtipo),
      ),
    );

    final flujo = await solicitud.send().timeout(const Duration(seconds: 35));
    final respuesta = await http.Response.fromStream(
      flujo,
    ).timeout(const Duration(seconds: 35));
    if (respuesta.statusCode < 200 || respuesta.statusCode >= 300) {
      throw HttpException('HTTP ${respuesta.statusCode}: ${respuesta.body}');
    }
  }

  Future<int> sincronizar(
    String usuarioId, {
    Map<String, String> idsServidorPorClaveLocal = const {},
  }) async {
    var enviados = 0;
    final pendientes = await obtenerPendientes(usuarioId);
    for (final fila in pendientes) {
      var servidorId = (fila['caracterizacion_id'] ?? '').toString().trim();
      if (servidorId.isEmpty) {
        final clave = (fila['registro_local_clave'] ?? '').toString();
        servidorId = idsServidorPorClaveLocal[clave] ?? '';
      }
      if (servidorId.isEmpty) continue;
      try {
        final lista = Map<String, dynamic>.from(fila);
        lista['caracterizacion_id'] = servidorId;
        await _subirFila(lista);
        await _conBase<void>((db) async {
          await _asegurarTabla(db);
          await db.update(
            _tabla,
            {
              'sincronizado': 1,
              'caracterizacion_id': servidorId,
              'ultimo_error': null,
            },
            where: 'clave = ? AND usuario_id = ? AND sincronizado = 0',
            whereArgs: [fila['clave'], usuarioId],
          );
        }, null);
        enviados++;
      } catch (e) {
        debugPrint('Evidencia fenotipica pendiente: $e');
        await _conBase<void>((db) async {
          await _asegurarTabla(db);
          await db.update(
            _tabla,
            {'ultimo_error': e.toString()},
            where: 'clave = ? AND usuario_id = ?',
            whereArgs: [fila['clave'], usuarioId],
          );
        }, null);
      }
    }
    return enviados;
  }

  Future<List<Map<String, dynamic>>> listarServidor({
    String? caracterizacionId,
    String? parcelaId,
    String? germoplasmaId,
    String? seccion,
    String? caracteristica,
    String? tipoMedio,
    int limite = 50,
    int pagina = 1,
  }) async {
    final parametros = <String, String>{
      'limite': limite.toString(),
      'pagina': pagina.toString(),
    };
    _campoOpcional(parametros, 'caracterizacion_id', caracterizacionId);
    _campoOpcional(parametros, 'parcela_id', parcelaId);
    _campoOpcional(parametros, 'germoplasma_id', germoplasmaId);
    _campoOpcional(parametros, 'seccion', seccion);
    _campoOpcional(parametros, 'caracteristica', caracteristica);
    _campoOpcional(parametros, 'tipo_medio', tipoMedio);

    final respuesta = await http
        .get(
          _uri('/evidencias-fenotipicas', parametros),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer ${await _token()}',
          },
        )
        .timeout(const Duration(seconds: 25));
    if (respuesta.statusCode < 200 || respuesta.statusCode >= 300) {
      throw HttpException('GET evidencias: HTTP ${respuesta.statusCode}');
    }
    final cuerpo = jsonDecode(utf8.decode(respuesta.bodyBytes));
    if (cuerpo is List) {
      return cuerpo
          .whereType<Map>()
          .map((x) => Map<String, dynamic>.from(x))
          .toList();
    }
    if (cuerpo is Map) {
      for (final clave in [
        'items',
        'resultados',
        'registros',
        'data',
        'datos',
        'evidencias',
      ]) {
        final lista = cuerpo[clave];
        if (lista is List) {
          return lista
              .whereType<Map>()
              .map((x) => Map<String, dynamic>.from(x))
              .toList();
        }
      }
    }
    throw const FormatException('Respuesta de evidencias no reconocida');
  }

  Future<void> eliminarServidor(String mongoId) async {
    if (mongoId.trim().isEmpty) throw ArgumentError('Falta mongo_id');
    final respuesta = await http
        .delete(
          _uri('/evidencias-fenotipicas/${Uri.encodeComponent(mongoId)}'),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer ${await _token()}',
          },
        )
        .timeout(const Duration(seconds: 35));
    if (respuesta.statusCode < 200 || respuesta.statusCode >= 300) {
      throw HttpException('DELETE evidencia: HTTP ${respuesta.statusCode}');
    }
  }

  Future<void> eliminarLocal(String clave, String usuarioId) async {
    final filas = await _conBase<List<Map<String, dynamic>>>((db) async {
      await _asegurarTabla(db);
      final resultado = await db.query(
        _tabla,
        where: 'clave = ? AND usuario_id = ?',
        whereArgs: [clave, usuarioId],
        limit: 1,
      );
      if (resultado.isEmpty) return <Map<String, dynamic>>[];
      await db.delete(
        _tabla,
        where: 'clave = ? AND usuario_id = ?',
        whereArgs: [clave, usuarioId],
      );
      return resultado.map((e) => Map<String, dynamic>.from(e)).toList();
    }, <Map<String, dynamic>>[]);

    for (final fila in filas) {
      final ruta = fila['ruta_archivo']?.toString() ?? '';
      if (ruta.isEmpty) continue;
      final archivo = File(ruta);
      if (await archivo.exists()) {
        final otras = await _conBase<int>((db) async {
          await _asegurarTabla(db);
          final resultado = await db.rawQuery(
            'SELECT COUNT(*) AS total FROM $_tabla WHERE ruta_archivo = ?',
            [ruta],
          );
          return Sqflite.firstIntValue(resultado) ?? 0;
        }, 0);
        if (otras == 0) {
          try {
            await archivo.delete();
          } catch (e) {
            debugPrint('No se pudo eliminar archivo local: $e');
          }
        }
      }
    }
  }
}