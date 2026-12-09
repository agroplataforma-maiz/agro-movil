import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:Agromaiz/services/consulta_offline_service.dart';
import 'package:Agromaiz/models/caracterizacion_maiz_model.dart';
import 'package:Agromaiz/services/api_service.dart';

class CaracterizacionOfflineRepo {
  static const _fichas = 'caracterizacion_fichas_local';
  static const _registros = 'caracterizacion_registros_local';

  Future<void> _tablas(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_fichas (
        clave TEXT PRIMARY KEY,
        parcela_id TEXT NOT NULL,
        germoplasma_id TEXT NOT NULL,
        creada TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_registros (
        clave TEXT PRIMARY KEY,
        ficha TEXT NOT NULL,
        contenido TEXT NOT NULL,
        fecha TEXT NOT NULL,
        sincronizado INTEGER NOT NULL DEFAULT 0,
        servidor_id TEXT,
        ultimo_error TEXT
      )
    ''');
    final columnas = await db.rawQuery('PRAGMA table_info($_registros)');
    if (!columnas.any((c) => c['name'] == 'ultimo_error')) {
      await db.execute('ALTER TABLE $_registros ADD COLUMN ultimo_error TEXT');
    }
  }

  String claveFicha(String parcela, String germoplasma) =>
      '$parcela::$germoplasma';

  Future<void> crearFicha(String parcela, String germoplasma) async {
    await ConsultaOffline.conBase<void>((db) async {
      await _tablas(db);
      await db.insert(_fichas, {
        'clave': claveFicha(parcela, germoplasma),
        'parcela_id': parcela,
        'germoplasma_id': germoplasma,
        'creada': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }, null);
  }

  Future<List<Map<String, dynamic>>> fichas() =>
      ConsultaOffline.conBase<List<Map<String, dynamic>>>((db) async {
        await _tablas(db);
        final filas = await db.query(_fichas, orderBy: 'creada DESC');
        return filas.map((e) => Map<String, dynamic>.from(e)).toList();
      }, <Map<String, dynamic>>[]);

  Future<String> guardar(String ficha, CaracterizacionMaizModel modelo) async {
    if (ficha.isEmpty) throw ArgumentError('Falta la ficha');
    final fecha = DateTime.now();
    final clave =
        '${fecha.microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}';
    final guardada = await ConsultaOffline.conBase<String>((db) async {
      await _tablas(db);
      await db.insert(_registros, {
        'clave': clave,
        'ficha': ficha,
        'contenido': jsonEncode(modelo.toJson()),
        'fecha': fecha.toIso8601String(),
        'sincronizado': 0,
        'servidor_id': null,
        'ultimo_error': null,
      }, conflictAlgorithm: ConflictAlgorithm.abort);
      return clave;
    }, '');
    if (guardada.isEmpty) {
      throw StateError('No fue posible guardar la caracterizacion en SQLite');
    }
    return guardada;
  }

  Future<List<Map<String, dynamic>>> registros({String? ficha}) =>
      ConsultaOffline.conBase<List<Map<String, dynamic>>>((db) async {
        await _tablas(db);
        final filas = await db.query(
          _registros,
          where: ficha == null ? null : 'ficha = ?',
          whereArgs: ficha == null ? null : [ficha],
          orderBy: 'fecha DESC',
        );
        return filas.map((e) => Map<String, dynamic>.from(e)).toList();
      }, <Map<String, dynamic>>[]);

  Future<Map<String, String>> idsSincronizados() async {
    final filas = await registros();
    final ids = <String, String>{};
    for (final fila in filas) {
      final clave = (fila['clave'] ?? '').toString();
      final id = (fila['servidor_id'] ?? '').toString().trim();
      if (fila['sincronizado'] == 1 && clave.isNotEmpty && id.isNotEmpty) {
        ids[clave] = id;
      }
    }
    return ids;
  }

  Future<void> quitarPorServidorId(String servidorId) async {
    await ConsultaOffline.conBase<void>((db) async {
      await _tablas(db);
      await db.delete(
        _registros,
        where: 'servidor_id = ? AND sincronizado = 1',
        whereArgs: [servidorId],
      );
    }, null);
  }

  Future<int> sincronizar(ApiService api) async {
    var enviados = 0;
    final pendientes = (await registros())
        .where((e) => e['sincronizado'] != 1)
        .toList();
    for (final fila in pendientes) {
      try {
        final contenido = Map<String, dynamic>.from(
          jsonDecode(fila['contenido'] as String) as Map,
        );
        final creado = await api.crearCaracterizacionMaiz(
          CaracterizacionMaizModel.fromJson(contenido),
        );
        final id = creado.id?.trim() ?? '';
        if (id.isEmpty) {
          throw StateError('El servidor no devolvio el ID de caracterizacion');
        }
        final actualizado = await ConsultaOffline.conBase<int>((db) async {
          await _tablas(db);
          return db.update(
            _registros,
            {'sincronizado': 1, 'servidor_id': id, 'ultimo_error': null},
            where: 'clave = ? AND sincronizado = 0',
            whereArgs: [fila['clave']],
          );
        }, 0);
        if (actualizado != 1) {
          throw StateError('No se pudo confirmar el ID remoto en SQLite');
        }
        enviados++;
      } catch (e, stackTrace) {
        debugPrint('========== ERROR SINCRONIZACION MAIZ ==========');
        debugPrint('Registro local: ${fila['clave']}');
        debugPrint('Tipo de error: ${e.runtimeType}');
        debugPrint('Mensaje: $e');
        debugPrintStack(stackTrace: stackTrace);
        debugPrint('===============================================');
        await ConsultaOffline.conBase<void>((db) async {
          await _tablas(db);
          await db.update(
            _registros,
            {'ultimo_error': e.toString()},
            where: 'clave = ? AND sincronizado = 0',
            whereArgs: [fila['clave']],
          );
        }, null);
      }
    }
    return enviados;
  }
}