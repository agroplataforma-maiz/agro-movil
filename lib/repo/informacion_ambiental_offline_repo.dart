import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:Agromaiz/database/agro_database.dart';
import 'package:Agromaiz/models/informacion_ambiental_model.dart';
import 'package:Agromaiz/services/api_service.dart';

class InformacionAmbientalOfflineRepo {
  Future<Database> get _db async {
    final db = await AgroDatabase.instance.database;
    await db.execute(
      'CREATE TABLE IF NOT EXISTS ambiental_cache (usuario_id TEXT NOT NULL, id TEXT NOT NULL, datos_json TEXT NOT NULL, PRIMARY KEY(usuario_id,id))',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS ambiental_cola (local_id TEXT PRIMARY KEY, usuario_id TEXT NOT NULL, mongo_id TEXT, operacion TEXT NOT NULL, datos_json TEXT, creado_en TEXT NOT NULL, error TEXT)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_ambiental_cola_usuario ON ambiental_cola(usuario_id, creado_en)',
    );
    return db;
  }

  String _nuevoId(String prefijo) =>
      '${prefijo}_${DateTime.now().microsecondsSinceEpoch}';

  Future<void> actualizarCache(
    String usuario,
    List<InformacionAmbientalModel> datos,
  ) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete(
        'ambiental_cache',
        where: 'usuario_id = ?',
        whereArgs: [usuario],
      );
      for (final m in datos) {
        if (m.id != null && m.id!.isNotEmpty) {
          await txn.insert('ambiental_cache', {
            'usuario_id': usuario,
            'id': m.id!,
            'datos_json': jsonEncode(m.toJson()),
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
    });
  }

  Future<List<InformacionAmbientalModel>> listar(
    String usuario, {
    String? parcelaId,
    String? fecha,
    String? fuenteDatos,
  }) async {
    final db = await _db;
    final cache = await db.query(
      'ambiental_cache',
      where: 'usuario_id = ?',
      whereArgs: [usuario],
    );
    final mapa = <String, InformacionAmbientalModel>{};
    for (final fila in cache) {
      final id = fila['id'].toString();
      final data = Map<String, dynamic>.from(
        jsonDecode(fila['datos_json'] as String) as Map,
      );
      mapa[id] = InformacionAmbientalModel.fromJson({...data, 'id': id});
    }
    final cola = await db.query(
      'ambiental_cola',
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
      final data = Map<String, dynamic>.from(
        jsonDecode(fila['datos_json'] as String) as Map,
      );
      mapa[id] = InformacionAmbientalModel.fromJson({...data, 'id': id});
    }
    return mapa.values
        .where(
          (m) =>
              (parcelaId == null || m.parcelaId == parcelaId) &&
              (fecha == null || m.fecha == fecha) &&
              (fuenteDatos == null || m.fuenteDatos == fuenteDatos),
        )
        .toList();
  }

  void _validarFuente(InformacionAmbientalModel m) {
    if (m.fuenteDatos == 'sensor' &&
        (m.identificadorFuente == null ||
            m.identificadorFuente!.trim().isEmpty)) {
      throw StateError(
        'Debes proporcionar identificador_fuente cuando la fuente sea un sensor.',
      );
    }
  }

  Future<void> crear(String usuario, InformacionAmbientalModel m) async {
    _validarFuente(m);
    final db = await _db;
    await db.insert('ambiental_cola', {
      'local_id': _nuevoId('local'),
      'usuario_id': usuario,
      'operacion': 'create',
      'datos_json': jsonEncode(m.toJson()),
      'creado_en': DateTime.now().toIso8601String(),
    });
  }

  Future<void> actualizar(
    String usuario,
    String id,
    InformacionAmbientalModel m,
  ) async {
    _validarFuente(m);
    final db = await _db;
    if (id.startsWith('local_')) {
      final n = await db.update(
        'ambiental_cola',
        {'datos_json': jsonEncode(m.toJson()), 'error': null},
        where: 'usuario_id = ? AND local_id = ? AND operacion = ?',
        whereArgs: [usuario, id, 'create'],
      );
      if (n == 0) throw StateError('No existe el registro local pendiente.');
      return;
    }
    await db.transaction((txn) async {
      await txn.delete(
        'ambiental_cola',
        where: 'usuario_id = ? AND mongo_id = ? AND operacion = ?',
        whereArgs: [usuario, id, 'update'],
      );
      await txn.insert('ambiental_cola', {
        'local_id': _nuevoId('update'),
        'usuario_id': usuario,
        'mongo_id': id,
        'operacion': 'update',
        'datos_json': jsonEncode(m.toJson()),
        'creado_en': DateTime.now().toIso8601String(),
      });
    });
  }

  Future<void> eliminar(String usuario, String id) async {
    final db = await _db;
    if (id.startsWith('local_')) {
      await db.delete(
        'ambiental_cola',
        where: 'usuario_id = ? AND local_id = ? AND operacion = ?',
        whereArgs: [usuario, id, 'create'],
      );
      return;
    }
    await db.transaction((txn) async {
      await txn.delete(
        'ambiental_cola',
        where: 'usuario_id = ? AND mongo_id = ?',
        whereArgs: [usuario, id],
      );
      await txn.insert('ambiental_cola', {
        'local_id': _nuevoId('delete'),
        'usuario_id': usuario,
        'mongo_id': id,
        'operacion': 'delete',
        'creado_en': DateTime.now().toIso8601String(),
      });
    });
  }

  Future<int> pendientes(String usuario) async {
    final db = await _db;
    final filas = await db.rawQuery(
      'SELECT COUNT(*) AS n FROM ambiental_cola WHERE usuario_id = ?',
      [usuario],
    );
    return (filas.first['n'] as int?) ?? 0;
  }

  /// Sincroniza en orden y conserva cualquier operación fallida para reintento.
  Future<void> sincronizar(String usuario, ApiService api) async {
    final db = await _db;
    final filas = await db.query(
      'ambiental_cola',
      where: 'usuario_id = ?',
      whereArgs: [usuario],
      orderBy: 'creado_en ASC, rowid ASC',
    );
    for (final fila in filas) {
      final localId = fila['local_id'].toString();
      final mongoId = fila['mongo_id']?.toString();
      final operacion = fila['operacion'].toString();
      try {
        if (operacion == 'create') {
          final data = Map<String, dynamic>.from(
            jsonDecode(fila['datos_json'] as String) as Map,
          );
          await api.crearInformacionAmbiental(
            InformacionAmbientalModel.fromJson(data),
          );
        } else if (operacion == 'update') {
          final data = Map<String, dynamic>.from(
            jsonDecode(fila['datos_json'] as String) as Map,
          );
          await api.actualizarInformacionAmbiental(
            mongoId!,
            InformacionAmbientalModel.fromJson(data),
          );
        } else if (operacion == 'delete') {
          await api.eliminarInformacionAmbiental(mongoId!);
        }
        await db.delete(
          'ambiental_cola',
          where: 'usuario_id = ? AND local_id = ?',
          whereArgs: [usuario, localId],
        );
      } catch (e) {
        await db.update(
          'ambiental_cola',
          {'error': e.toString()},
          where: 'usuario_id = ? AND local_id = ?',
          whereArgs: [usuario, localId],
        );
        throw StateError('No se pudo sincronizar $operacion ($localId): $e');
      }
    }
    if (await pendientes(usuario) == 0) {
      try {
        await actualizarCache(usuario, await api.obtenerInformacionAmbiental());
      } catch (_) {}
    }
  }
}