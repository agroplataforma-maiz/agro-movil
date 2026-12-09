import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:Agromaiz/services/api_service.dart';
import 'package:Agromaiz/repo/observaciones_imagen_repo.dart';
import 'package:sqflite/sqflite.dart';
import 'package:Agromaiz/models/observaciones_fenologicas_model.dart';

class ObservacionesPendientesRepo {
  static Database? _db;
  final CaracterizacionMultimediaRepo _multimedia =
      CaracterizacionMultimediaRepo();
  static bool _enCurso = false;

  Future<void> _asegurarEsquema(Database db) async {
    await db.execute('''CREATE TABLE IF NOT EXISTS observaciones_pendientes (
      id TEXT PRIMARY KEY,
      usuario_id TEXT NOT NULL,
      datos_json TEXT NOT NULL,
      fotos_json TEXT NOT NULL,
      capturista TEXT NOT NULL,
      creado_en TEXT NOT NULL,
      estado TEXT NOT NULL DEFAULT 'pendiente',
      servidor_id TEXT,
      fotos_migradas INTEGER NOT NULL DEFAULT 0,
      ultimo_error TEXT
    )''');

    final columnas = await db.rawQuery(
      'PRAGMA table_info(observaciones_pendientes)',
    );
    final nombres = columnas.map((c) => c['name'].toString()).toSet();
    if (!nombres.contains('servidor_id')) {
      await db.execute(
        'ALTER TABLE observaciones_pendientes ADD COLUMN servidor_id TEXT',
      );
    }
    if (!nombres.contains('fotos_migradas')) {
      await db.execute(
        'ALTER TABLE observaciones_pendientes ADD COLUMN fotos_migradas INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (!nombres.contains('ultimo_error')) {
      await db.execute(
        'ALTER TABLE observaciones_pendientes ADD COLUMN ultimo_error TEXT',
      );
    }
  }

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    final dir = await getDatabasesPath();
    _db = await openDatabase(
      '$dir/agromaiz_observaciones_pendientes.db',
      version: 2,
      onCreate: (db, _) async => _asegurarEsquema(db),
      onUpgrade: (db, anterior, nueva) async => _asegurarEsquema(db),
      onOpen: (db) async => _asegurarEsquema(db),
    );
    return _db!;
  }

  Future<void> guardar({
    required ObservacionFenologicaModel observacion,
    required String usuarioId,
    required String capturista,
    required List<FotoCaracterizacionCapturada> fotos,
  }) async {
    final db = await database;
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    await _multimedia.guardarFotografias(
      ficha: 'observacion_fenologica',
      fotos: fotos,
      registroLocalClave: id,
    );
    try {
      await db.insert('observaciones_pendientes', {
        'id': id,
        'usuario_id': usuarioId,
        'datos_json': jsonEncode(observacion.toJson()),
        'fotos_json': '[]',
        'capturista': capturista,
        'creado_en': DateTime.now().toIso8601String(),
        'estado': 'pendiente',
      });
    } catch (_) {
      await _multimedia.eliminarFotografiasPorClaveLocal(id);
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> listar(String usuarioId) async {
    final db = await database;
    final rows = await db.query(
      'observaciones_pendientes',
      where: 'usuario_id = ? AND estado != ?',
      whereArgs: [usuarioId, 'sincronizado'],
      orderBy: 'creado_en DESC',
    );
    final multimedia = await _multimedia.registros(
      ficha: 'observacion_fenologica',
    );
    return rows.map((r) {
      final id = r['id']?.toString();
      final vinculadas = multimedia.where(
        (f) => f['registro_local_clave']?.toString() == id,
      );
      final anteriores = List<String>.from(
        jsonDecode(r['fotos_json'] as String) as List,
      );
      return <String, dynamic>{
        ...r,
        'datos': Map<String, dynamic>.from(
          jsonDecode(r['datos_json'] as String) as Map,
        ),
        'rutas_fotos': [
          ...anteriores,
          ...vinculadas.map((f) => f['ruta_archivo'].toString()),
        ],
      };
    }).toList();
  }

  Future<void> eliminar(String id, String usuarioId) async {
    final db = await database;
    final rows = await db.query(
      'observaciones_pendientes',
      columns: ['fotos_json'],
      where: 'id = ? AND usuario_id = ?',
      whereArgs: [id, usuarioId],
      limit: 1,
    );
    if (rows.isEmpty) return;
    if (rows.first['fotos_json'] != null) {
      final estado = await db.query(
        'observaciones_pendientes',
        columns: ['servidor_id'],
        where: 'id = ? AND usuario_id = ?',
        whereArgs: [id, usuarioId],
        limit: 1,
      );
      if (estado.isNotEmpty &&
          (estado.first['servidor_id']?.toString().isNotEmpty ?? false)) {
        throw StateError(
          'Esta observación ya fue enviada; no se puede borrar como pendiente.',
        );
      }
    }
    await db.delete(
      'observaciones_pendientes',
      where: 'id = ? AND usuario_id = ?',
      whereArgs: [id, usuarioId],
    );
    await _multimedia.eliminarFotografiasPorClaveLocal(id);
  }

  Future<int> sincronizar(String usuarioId, ApiService api) async {
    if (_enCurso) return 0;
    _enCurso = true;
    var enviados = 0;
    try {
      final db = await database;
      final filas = await db.query(
        'observaciones_pendientes',
        where: 'usuario_id = ?',
        whereArgs: [usuarioId],
        orderBy: 'creado_en ASC',
      );
      final ids = <String, String>{};
      for (final fila in filas) {
        final clave = fila['id'].toString();
        try {
          var servidorId = fila['servidor_id']?.toString() ?? '';
          if (servidorId.isEmpty) {
            final datos = Map<String, dynamic>.from(
              jsonDecode(fila['datos_json'] as String) as Map,
            );
            final creado = await api.crearObservacionFenologica(
              ObservacionFenologicaModel.fromJson(datos),
            );
            servidorId = creado.id?.trim() ?? '';
            if (servidorId.isEmpty) {
              throw StateError(
                'El servidor no devolvió el ID de la observación. Verifica antes de reintentar para evitar duplicados.',
              );
            }
            await db.update(
              'observaciones_pendientes',
              {
                'servidor_id': servidorId,
                'estado': 'formulario_enviado',
                'ultimo_error': null,
              },
              where: 'id = ? AND usuario_id = ?',
              whereArgs: [clave, usuarioId],
            );
            enviados++;
          }
          ids[clave] = servidorId;
          if (fila['fotos_migradas'] != 1) {
            final rutas = List<String>.from(
              jsonDecode(fila['fotos_json'] as String) as List,
            );
            if (rutas.isNotEmpty) {
              final fotos = <FotoCaracterizacionCapturada>[];
              for (final ruta in rutas) {
                final archivo = File(ruta);
                if (!await archivo.exists())
                  throw StateError('Falta la foto local: $ruta');
                fotos.add(
                  FotoCaracterizacionCapturada(
                    archivo: archivo,
                    seccion: 'general',
                    fechaCaptura: await archivo.lastModified(),
                    datosFormulario: const {},
                  ),
                );
              }
              await _multimedia.guardarFotografias(
                ficha: 'observacion_fenologica',
                fotos: fotos,
                registroLocalClave: clave,
              );
            }
            await db.update(
              'observaciones_pendientes',
              {'fotos_migradas': 1},
              where: 'id = ?',
              whereArgs: [clave],
            );
          }
        } catch (e) {
          debugPrint('Observación pendiente $clave: $e');
          await db.update(
            'observaciones_pendientes',
            {'ultimo_error': '$e'},
            where: 'id = ?',
            whereArgs: [clave],
          );
        }
      }
      await _multimedia.sincronizar(
        ids,
        observacionFenologica: true,
        ficha: 'observacion_fenologica',
      );
      final fotos = await _multimedia.registros(
        ficha: 'observacion_fenologica',
      );
      for (final fila in filas) {
        final clave = fila['id'].toString();
        if (!ids.containsKey(clave)) continue;
        final asociadas = fotos.where(
          (f) => f['registro_local_clave']?.toString() == clave,
        );
        if (asociadas.any((f) => f['sincronizado'] != 1)) {
          await db.update(
            'observaciones_pendientes',
            {
              'estado': 'formulario_enviado',
              'ultimo_error':
                  'Formulario registrado. Hay fotografías pendientes de subir; se reintentará después.',
            },
            where: 'id = ?',
            whereArgs: [clave],
          );
          continue;
        }
        final actual = await db.query(
          'observaciones_pendientes',
          where: 'id = ?',
          whereArgs: [clave],
          limit: 1,
        );
        if (actual.isEmpty || actual.first['fotos_migradas'] != 1) continue;
        await db.update(
          'observaciones_pendientes',
          {'estado': 'sincronizado', 'ultimo_error': null},
          where: 'id = ?',
          whereArgs: [clave],
        );
      }
      return enviados;
    } finally {
      _enCurso = false;
    }
  }
}