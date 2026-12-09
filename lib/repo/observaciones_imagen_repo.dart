import 'dart:io';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:Agromaiz/services/api_service.dart';
import 'package:Agromaiz/services/almacenamiento_imagen_service.dart';
import 'package:Agromaiz/services/consulta_offline_service.dart';
import 'package:Agromaiz/services/shared_preferences_service.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:sqflite/sqflite.dart';
import 'dart:convert';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

class FotoCaracterizacionCapturada {
  final File archivo;
  final String seccion;
  final String? subtipo;
  final String? descripcion;
  final DateTime fechaCaptura;
  final double? latitud;
  final double? longitud;
  final double? altitud;
  final double? precisionGps;
  final Map<String, String> datosFormulario;

  const FotoCaracterizacionCapturada({
    required this.archivo,
    required this.seccion,
    required this.fechaCaptura,
    required this.datosFormulario,
    this.subtipo,
    this.descripcion,
    this.latitud,
    this.longitud,
    this.altitud,
    this.precisionGps,
  });
}

class CaracterizacionMultimediaRepo {
  static const _tabla = 'caracterizacion_multimedia_local';
  final _almacenamiento = AlmacenamientoImagenService();
  final _preferencias = SharedPreferencesService();

  Future<File> _archivoPersistente(File original) async {
    final documentos = await getApplicationDocumentsDirectory();
    final carpeta = path.normalize(
      path.join(documentos.path, 'agromaiz', 'imagenes'),
    );
    final ruta = path.normalize(original.absolute.path);
    if (path.isWithin(carpeta, ruta)) return original;
    return _almacenamiento.guardarImagen(original);
  }

  Future<void> _asegurarTabla(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_tabla (
        clave TEXT PRIMARY KEY,
        ficha TEXT NOT NULL,
        registro_local_clave TEXT,
        servidor_id TEXT,
        ruta_archivo TEXT NOT NULL,
        seccion TEXT NOT NULL,
        tipo_medio TEXT NOT NULL,
        subtipo TEXT,
        descripcion TEXT,
        fecha_captura TEXT NOT NULL,
        metadata_json TEXT NOT NULL,
        fecha_registro TEXT NOT NULL,
        sincronizado INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_${_tabla}_ficha ON $_tabla(ficha)',
    );
  }

  Future<void> guardarFotografias({
    required String ficha,
    required List<FotoCaracterizacionCapturada> fotos,
    String? registroLocalClave,
    String? servidorId,
  }) async {
    if (fotos.isEmpty) return;
    if ((registroLocalClave == null || registroLocalClave.isEmpty) &&
        (servidorId == null || servidorId.isEmpty)) {
      throw StateError('La fotografía debe asociarse a una caracterización.');
    }

    final filas = <Map<String, Object?>>[];
    for (var i = 0; i < fotos.length; i++) {
      final foto = fotos[i];
      if (!await foto.archivo.exists()) {
        throw FileSystemException(
          'La fotografía ya no está disponible',
          foto.archivo.path,
        );
      }
      final persistida = await _archivoPersistente(foto.archivo);
      final fecha = DateTime.now();
      filas.add({
        'clave':
            '${fecha.microsecondsSinceEpoch}_${i}_${foto.archivo.path.hashCode}',
        'ficha': ficha,
        'registro_local_clave': registroLocalClave,
        'servidor_id': servidorId,
        'ruta_archivo': persistida.path,
        'seccion': foto.seccion,
        'tipo_medio': 'imagen',
        'subtipo': foto.subtipo,
        'descripcion': foto.descripcion,
        'fecha_captura': foto.fechaCaptura.toUtc().toIso8601String(),
        'metadata_json': jsonEncode({
          ...foto.datosFormulario,
          'latitud': foto.latitud,
          'longitud': foto.longitud,
          'altitud_m': foto.altitud,
          'precision_gps': foto.precisionGps,
        }),
        'fecha_registro': fecha.toIso8601String(),
        'sincronizado': 0,
      });
    }

    final guardadas = await ConsultaOffline.conBase<int>((db) async {
      await _asegurarTabla(db);
      return db.transaction<int>((txn) async {
        var guardadas = 0;
        for (final fila in filas) {
          await txn.insert(
            _tabla,
            fila,
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
          guardadas++;
        }
        return guardadas;
      });
    }, 0);
    if (guardadas != filas.length) {
      throw StateError(
        'No fue posible registrar las fotografías en la base local.',
      );
    }
  }

  Future<List<Map<String, dynamic>>> registros({String? ficha}) {
    return ConsultaOffline.conBase<List<Map<String, dynamic>>>((db) async {
      await _asegurarTabla(db);
      final filas = await db.query(
        _tabla,
        where: ficha == null ? null : 'ficha = ?',
        whereArgs: ficha == null ? null : [ficha],
        orderBy: 'fecha_registro DESC',
      );
      return filas.map((r) => Map<String, dynamic>.from(r)).toList();
    }, <Map<String, dynamic>>[]);
  }

  Future<int> sincronizar(
    Map<String, String> idsServidorPorClaveLocal, {
    bool observacionFenologica = false,
    String? ficha,
  }) async {
    var enviados = 0;
    final pendientes = (await registros(
      ficha: ficha,
    )).where((r) => r['sincronizado'] != 1);
    for (final foto in pendientes) {
      final idDirecto = foto['servidor_id']?.toString() ?? '';
      final claveLocal = foto['registro_local_clave']?.toString() ?? '';
      final mongoId = idDirecto.isNotEmpty
          ? idDirecto
          : idsServidorPorClaveLocal[claveLocal] ?? '';
      if (mongoId.isEmpty) continue;

      final archivo = File(foto['ruta_archivo'] as String);
      if (!await archivo.exists()) {
        continue;
      }
      try {
        await _enviarMultimedia(
          mongoId,
          foto,
          archivo,
          observacionFenologica: observacionFenologica,
        );
        await ConsultaOffline.conBase<void>((db) async {
          await _asegurarTabla(db);
          await db.update(
            _tabla,
            {'sincronizado': 1, 'servidor_id': mongoId},
            where: 'clave = ? AND sincronizado = 0',
            whereArgs: [foto['clave']],
          );
        }, null);
        enviados++;
      } catch (e) {
        debugPrint('No se pudo sincronizar la foto de caracterización: $e');
      }
    }
    return enviados;
  }

  Future<void> _enviarMultimedia(
    String mongoId,
    Map<String, dynamic> registro,
    File archivo, {
    bool observacionFenologica = false,
  }) async {
    final recurso = observacionFenologica
        ? 'observaciones-fenologicas'
        : 'caracterizaciones';
    debugPrint('==========================================');
    debugPrint(' SUBIDA DE FOTOGRAFIA');
    debugPrint(' MONGO ID: $mongoId');
    debugPrint(
      ' ENDPOINT: ${ApiService.baseUrl}/fenotipo/$recurso/$mongoId/multimedia',
    );
    debugPrint(' ARCHIVO: ${archivo.path}');
    debugPrint('==========================================');
    final token = await _preferencias.obtenerToken();
    if (token == null || token.isEmpty) {
      throw StateError('No existe token de autenticación.');
    }
    final tamanoBytes = await archivo.length();
    final reloj = Stopwatch()..start();
    debugPrint(
      '[Caracterización multimedia] Iniciando POST; archivo: '
      '${(tamanoBytes / 1024).toStringAsFixed(1)} KB; '
      'mongo_id: $mongoId',
    );
    final request = http.MultipartRequest(
      'POST',
      Uri.parse(
        '${ApiService.baseUrl}/fenotipo/$recurso/'
        '${Uri.encodeComponent(mongoId)}/multimedia',
      ),
    );
    request.headers['Accept'] = 'application/json';
    request.headers['Authorization'] = 'Bearer $token';
    final seccionGuardada = registro['seccion']
        ?.toString()
        .trim()
        .toLowerCase();
    request.fields['seccion'] =
        seccionGuardada == 'observaciones' ||
            seccionGuardada == null ||
            seccionGuardada.isEmpty
        ? 'general'
        : seccionGuardada;
    request.fields['tipo_medio'] = 'imagen';
    final subtipo = registro['subtipo']?.toString().trim() ?? '';
    if (subtipo.isNotEmpty) request.fields['subtipo'] = subtipo;
    final descripcion = registro['descripcion']?.toString().trim() ?? '';
    if (descripcion.isNotEmpty) request.fields['descripcion'] = descripcion;
    request.fields['fecha_captura'] = registro['fecha_captura'].toString();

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
    http.Response respuesta;
    try {
      debugPrint(
        '[Caracterización multimedia] Enviando multipart; '
        'seccion=${request.fields['seccion']}; '
        'tipo_medio=${request.fields['tipo_medio']}',
      );
      final streamed = await request.send().timeout(
        const Duration(seconds: 35),
      );
      debugPrint(
        '[Caracterización multimedia] Cabeceras recibidas: '
        'HTTP ${streamed.statusCode} en ${reloj.elapsedMilliseconds} ms',
      );
      respuesta = await http.Response.fromStream(
        streamed,
      ).timeout(const Duration(seconds: 35));
      debugPrint('========== RESULTADO SUBIDA ==========');
      debugPrint('Mongo ID: $mongoId');
      debugPrint('URL: ${request.url}');
      debugPrint('HTTP: ${respuesta.statusCode}');
      debugPrint('Respuesta: ${respuesta.body}');
      debugPrint('=====================================');
      debugPrint(
        '[Caracterización multimedia] Respuesta completa: '
        'HTTP ${respuesta.statusCode} en ${reloj.elapsedMilliseconds} ms',
      );
    } on TimeoutException {
      debugPrint(
        '[Caracterizacion multimedia] TIMEOUT despues de '
        '${reloj.elapsedMilliseconds} ms; ${tamanoBytes} bytes. '
        'Verificar GET antes de reintentar para evitar duplicados.',
      );
      rethrow;
    } finally {
      reloj.stop();
    }
    if (respuesta.statusCode < 200 || respuesta.statusCode >= 300) {
      throw HttpException(
        'Error ${respuesta.statusCode} al subir multimedia: ${respuesta.body}',
      );
    }
  }

  Future<List<Map<String, dynamic>>> listarMultimediaServidor(
    String mongoId, {
    String? seccion,
    bool observacionFenologica = false,
  }) async {
    if (mongoId.trim().isEmpty) return <Map<String, dynamic>>[];
    final token = await _preferencias.obtenerToken();
    if (token == null || token.isEmpty) {
      throw StateError('No hay sesión para consultar las fotografías.');
    }

    final recurso = observacionFenologica
        ? 'observaciones-fenologicas'
        : 'caracterizaciones';
    final base = Uri.parse(
      '${ApiService.baseUrl}/fenotipo/$recurso/'
      '${Uri.encodeComponent(mongoId)}/multimedia',
    );
    final uri = seccion == null || seccion.trim().isEmpty
        ? base
        : base.replace(queryParameters: {'seccion': seccion.trim()});
    final respuesta = await http
        .get(
          uri,
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(const Duration(seconds: 25));
    if (respuesta.statusCode < 200 || respuesta.statusCode >= 300) {
      throw HttpException('GET multimedia: error ${respuesta.statusCode}');
    }

    final cuerpo = utf8.decode(respuesta.bodyBytes).trim();
    debugPrint('========== MULTIMEDIA FENOLÓGICA ==========');
    debugPrint('Mongo ID: $mongoId');
    debugPrint('HTTP: ${respuesta.statusCode}');
    debugPrint('JSON: $cuerpo');
    debugPrint('==========================================');
    if (cuerpo.isEmpty) return <Map<String, dynamic>>[];
    final decodificado = jsonDecode(cuerpo);
    final lista = _extraerListaMultimedia(decodificado);
    if (lista == null) {
      throw const FormatException(
        'El servidor devolvió multimedia en un formato no reconocido.',
      );
    }
    return lista.map((item) {
      if (item is Map) return Map<String, dynamic>.from(item);
      if (item is String) return <String, dynamic>{'url': item};
      return <String, dynamic>{'descripcion': item.toString()};
    }).toList();
  }

  static List<dynamic>? _extraerListaMultimedia(dynamic json, [int nivel = 0]) {
    if (json is List) return json;
    if (json is! Map || nivel > 4) return null;
    for (final clave in <String>[
      'multimedia',
      'imagenes',
      'fotografias',
      'fotos',
      'archivos',
      'medios',
      'media',
      'items',
      'files',
      'results',
      'resultados',
      'data',
      'datos',
      'registros',
      'records',
      'contenido',
      'content',
    ]) {
      if (!json.containsKey(clave)) continue;
      final lista = _extraerListaMultimedia(json[clave], nivel + 1);
      if (lista != null) return lista;
    }
    if (json.containsKey('url') ||
        json.containsKey('archivo') ||
        json.containsKey('tipo_medio') ||
        json.containsKey('seccion')) {
      return <dynamic>[json];
    }
    return null;
  }

  Future<void> eliminarMultimediaServidor(
    String mongoId, {
    bool observacionFenologica = false,
  }) async {
    final fotos = await listarMultimediaServidor(
      mongoId,
      observacionFenologica: observacionFenologica,
    );
    final recurso = observacionFenologica
        ? 'observaciones-fenologicas'
        : 'caracterizaciones';
    final token = await _preferencias.obtenerToken();
    if (token == null || token.isEmpty) {
      throw StateError('No hay sesión para eliminar multimedia.');
    }
    for (final foto in fotos) {
      final id =
          (foto['media_id'] ?? foto['id'] ?? foto['_id'])?.toString() ?? '';
      if (id.isEmpty) {
        throw StateError(
          'El servidor no devolvió media_id de una fotografía. No se eliminó la caracterización.',
        );
      }
      final uri = Uri.parse(
        '${ApiService.baseUrl}/fenotipo/$recurso/'
        '${Uri.encodeComponent(mongoId)}/multimedia/${Uri.encodeComponent(id)}',
      );
      final respuesta = await http
          .delete(
            uri,
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 45));
      if (respuesta.statusCode < 200 || respuesta.statusCode >= 300) {
        throw HttpException(
          'DELETE multimedia $id: ${respuesta.statusCode} ${respuesta.body}',
        );
      }
    }
  }

  Future<void> eliminarFotografiasLocalesPorServidor(
    String mongoId, {
    Set<String> clavesLocales = const {},
  }) async {
    final fotos = (await registros())
        .where(
          (foto) =>
              foto['servidor_id']?.toString() == mongoId ||
              clavesLocales.contains(foto['registro_local_clave']?.toString()),
        )
        .toList();
    await ConsultaOffline.conBase<void>((db) async {
      await _asegurarTabla(db);
      for (final foto in fotos) {
        await db.delete(_tabla, where: 'clave = ?', whereArgs: [foto['clave']]);
      }
    }, null);
    for (final foto in fotos) {
      try {
        final archivo = File(foto['ruta_archivo'].toString());
        if (await archivo.exists()) await archivo.delete();
      } catch (e) {
        debugPrint('No se pudo retirar archivo local de multimedia: $e');
      }
    }
  }

  Future<void> eliminarFotografiasPorClaveLocal(String claveLocal) async {
    final fotos = (await registros())
        .where(
          (f) =>
              f['registro_local_clave']?.toString() == claveLocal &&
              (f['servidor_id'] == null || f['servidor_id'].toString().isEmpty),
        )
        .toList();
    await ConsultaOffline.conBase<void>((db) async {
      await _asegurarTabla(db);
      for (final foto in fotos) {
        await db.delete(_tabla, where: 'clave = ?', whereArgs: [foto['clave']]);
      }
    }, null);
    for (final foto in fotos) {
      final ruta = foto['ruta_archivo']?.toString();
      if (ruta == null || ruta.isEmpty) continue;
      try {
        final archivo = File(ruta);
        if (await archivo.exists()) await archivo.delete();
      } catch (e) {
        debugPrint('No se pudo eliminar fotografía local: $e');
      }
    }
  }

  Future<String?> tokenParaImagenes() => _preferencias.obtenerToken();
}