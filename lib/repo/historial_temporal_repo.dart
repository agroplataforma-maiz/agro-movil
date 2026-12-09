import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:Agromaiz/database/agro_database.dart';
import 'package:Agromaiz/models/historial_temporal_model.dart';
import 'package:Agromaiz/services/api_service.dart';

class HistorialTemporalOfflineRepo {
  Future<Database> get _db async {
    final db = await AgroDatabase.instance.database;
    await db.execute(
      'CREATE TABLE IF NOT EXISTS historial_cache (usuario_id TEXT NOT NULL, id TEXT NOT NULL, datos_json TEXT NOT NULL, PRIMARY KEY(usuario_id, id))',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS historial_cola (local_id TEXT PRIMARY KEY, usuario_id TEXT NOT NULL, mongo_id TEXT, operacion TEXT NOT NULL, datos_json TEXT, creado_en TEXT NOT NULL, error TEXT)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_historial_cola_usuario ON historial_cola(usuario_id, creado_en)',
    );
    return db;
  }

  String _id(String prefijo) =>
      '${prefijo}_${DateTime.now().microsecondsSinceEpoch}';
  Map<String, dynamic> _json(Object? value) =>
      Map<String, dynamic>.from(jsonDecode(value as String) as Map);

  Future<void> actualizarCache(
    String usuario,
    List<HistorialTemporalModel> eventos, {
    String? parcelaId,
  }) async {
    final db = await _db;
    await db.transaction((txn) async {
      if (parcelaId != null) {
        final filas = await txn.query(
          'historial_cache',
          where: 'usuario_id = ?',
          whereArgs: [usuario],
        );
        for (final fila in filas) {
          final datos = _json(fila['datos_json']);
          if (datos['parcela_id']?.toString() == parcelaId) {
            await txn.delete(
              'historial_cache',
              where: 'usuario_id = ? AND id = ?',
              whereArgs: [usuario, fila['id']],
            );
          }
        }
      } else {
        await txn.delete(
          'historial_cache',
          where: 'usuario_id = ?',
          whereArgs: [usuario],
        );
      }
      for (final evento in eventos) {
        final id = evento.id;
        if (id == null || id.isEmpty) continue;
        await txn.insert('historial_cache', {
          'usuario_id': usuario,
          'id': id,
          'datos_json': jsonEncode(evento.toJson()),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<List<HistorialTemporalModel>> listar(
    String usuario, {
    String? parcelaId,
    String? fechaDesde,
    String? fechaHasta,
    String? tipoEvento,
    String? moduloOrigen,
  }) async {
    final db = await _db;
    final mapa = <String, HistorialTemporalModel>{};
    final cache = await db.query(
      'historial_cache',
      where: 'usuario_id = ?',
      whereArgs: [usuario],
    );
    for (final fila in cache) {
      final id = fila['id'].toString();
      mapa[id] = HistorialTemporalModel.fromJson({
        ..._json(fila['datos_json']),
        'id': id,
      });
    }
    final cola = await db.query(
      'historial_cola',
      where: 'usuario_id = ?',
      whereArgs: [usuario],
      orderBy: 'creado_en ASC, rowid ASC',
    );
    for (final fila in cola) {
      final id = (fila['mongo_id'] ?? fila['local_id']).toString();
      if (fila['operacion'] == 'delete') {
        mapa.remove(id);
        continue;
      }
      mapa[id] = HistorialTemporalModel.fromJson({
        ..._json(fila['datos_json']),
        'id': id,
      });
    }
    final lista = mapa.values
        .where(
          (e) =>
              (parcelaId == null || e.parcelaId == parcelaId) &&
              (fechaDesde == null ||
                  e.fechaEvento.compareTo(fechaDesde) >= 0) &&
              (fechaHasta == null ||
                  e.fechaEvento.compareTo(fechaHasta) <= 0) &&
              (tipoEvento == null || e.tipoEvento == tipoEvento) &&
              (moduloOrigen == null || e.moduloOrigen == moduloOrigen),
        )
        .toList();
    lista.sort((a, b) => b.fechaEvento.compareTo(a.fechaEvento));
    return lista;
  }

  Future<void> crear(String usuario, HistorialTemporalModel evento) async {
    final db = await _db;
    await db.insert('historial_cola', {
      'local_id': _id('local'),
      'usuario_id': usuario,
      'operacion': 'create',
      'datos_json': jsonEncode(evento.toJson()),
      'creado_en': DateTime.now().toIso8601String(),
    });
  }

  Future<void> actualizar(
    String usuario,
    String id,
    HistorialTemporalModel evento,
  ) async {
    final db = await _db;
    if (id.startsWith('local_')) {
      final n = await db.update(
        'historial_cola',
        {'datos_json': jsonEncode(evento.toJson()), 'error': null},
        where: 'usuario_id = ? AND local_id = ? AND operacion = ?',
        whereArgs: [usuario, id, 'create'],
      );
      if (n == 0) throw StateError('No se encontró el evento local pendiente.');
      return;
    }
    await db.transaction((txn) async {
      await txn.delete(
        'historial_cola',
        where: 'usuario_id = ? AND mongo_id = ? AND operacion = ?',
        whereArgs: [usuario, id, 'update'],
      );
      await txn.insert('historial_cola', {
        'local_id': _id('update'),
        'usuario_id': usuario,
        'mongo_id': id,
        'operacion': 'update',
        'datos_json': jsonEncode(evento.toJson()),
        'creado_en': DateTime.now().toIso8601String(),
      });
    });
  }

  Future<void> eliminar(String usuario, String id) async {
    final db = await _db;
    if (id.startsWith('local_')) {
      await db.delete(
        'historial_cola',
        where: 'usuario_id = ? AND local_id = ? AND operacion = ?',
        whereArgs: [usuario, id, 'create'],
      );
      return;
    }
    await db.transaction((txn) async {
      await txn.delete(
        'historial_cola',
        where: 'usuario_id = ? AND mongo_id = ?',
        whereArgs: [usuario, id],
      );
      await txn.insert('historial_cola', {
        'local_id': _id('delete'),
        'usuario_id': usuario,
        'mongo_id': id,
        'operacion': 'delete',
        'creado_en': DateTime.now().toIso8601String(),
      });
    });
  }

  Future<Set<String>> idsPendientes(String usuario) async {
    final db = await _db;
    final filas = await db.query(
      'historial_cola',
      columns: ['local_id', 'mongo_id', 'operacion'],
      where: 'usuario_id = ? AND operacion IN (?, ?)',
      whereArgs: [usuario, 'create', 'update'],
    );
    return filas
        .map((fila) => (fila['mongo_id'] ?? fila['local_id']).toString())
        .toSet();
  }

  Future<int> pendientes(String usuario) async {
    final db = await _db;
    final r = await db.rawQuery(
      'SELECT COUNT(*) AS n FROM historial_cola WHERE usuario_id = ?',
      [usuario],
    );
    return (r.first['n'] as int?) ?? 0;
  }

  Future<void> sincronizar(String usuario, ApiService api) async {
    final db = await _db;
    final filas = await db.query(
      'historial_cola',
      where: 'usuario_id = ?',
      whereArgs: [usuario],
      orderBy: 'creado_en ASC, rowid ASC',
    );
    for (final fila in filas) {
      final localId = fila['local_id'].toString();
      final operacion = fila['operacion'].toString();
      final mongoId = fila['mongo_id']?.toString();
      try {
        if (operacion == 'create') {
          final data = _json(fila['datos_json']);
          await api.crearHistorialTemporal(
            _HistorialParaSincronizar.fromMap(data),
          );
        } else if (operacion == 'update') {
          final data = _json(fila['datos_json']);
          await api.actualizarHistorialTemporal(
            mongoId!,
            _HistorialParaSincronizar.fromMap(data),
          );
          await db.insert('historial_cache', {
            'usuario_id': usuario,
            'id': mongoId,
            'datos_json': jsonEncode(data),
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        } else if (operacion == 'delete') {
          await api.eliminarHistorialTemporal(mongoId!);
          await db.delete(
            'historial_cache',
            where: 'usuario_id = ? AND id = ?',
            whereArgs: [usuario, mongoId],
          );
        } else {
          throw StateError('Operación desconocida: $operacion');
        }
        await db.delete(
          'historial_cola',
          where: 'usuario_id = ? AND local_id = ?',
          whereArgs: [usuario, localId],
        );
      } catch (e) {
        await db.update(
          'historial_cola',
          {'error': e.toString()},
          where: 'usuario_id = ? AND local_id = ?',
          whereArgs: [usuario, localId],
        );
        throw StateError('No se pudo sincronizar $operacion ($localId): $e');
      }
    }
  }
}

class _HistorialParaSincronizar extends HistorialTemporalModel {
  const _HistorialParaSincronizar({
    required super.parcelaId,
    required super.fechaEvento,
    required super.tipoEvento,
    required super.moduloOrigen,
    super.ubicacion,
    super.descripcion,
    required super.evidencias,
    required super.datos,
  });

  factory _HistorialParaSincronizar.fromMap(Map<String, dynamic> data) {
    final m = HistorialTemporalModel.fromJson(data);
    return _HistorialParaSincronizar(
      parcelaId: m.parcelaId,
      fechaEvento: m.fechaEvento,
      tipoEvento: m.tipoEvento,
      moduloOrigen: m.moduloOrigen,
      ubicacion: m.ubicacion,
      descripcion: m.descripcion,
      evidencias: m.evidencias,
      datos: m.datos,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    final data = super.toJson();
    final gps = ubicacion;
    if (gps != null && gps['latitud'] != null && gps['longitud'] != null) {
      data['ubicacion'] = '${gps['latitud']}, ${gps['longitud']}';
    } else {
      data.remove('ubicacion');
    }
    data['descripcion'] = descripcion?.trim() ?? '';
    return data;
  }
}