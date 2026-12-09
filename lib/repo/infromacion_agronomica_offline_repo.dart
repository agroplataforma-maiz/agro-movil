import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:Agromaiz/database/agro_database.dart';
import 'package:Agromaiz/models/informacion_agronomica_model.dart';
import 'package:Agromaiz/services/api_service.dart';

class InformacionAgronomicaOfflineRepo {
  Future<Database> get _db async {
    final db = await AgroDatabase.instance.database;
    await db.execute(
      'CREATE TABLE IF NOT EXISTS agronomica_cache (usuario_id TEXT NOT NULL, id TEXT NOT NULL, parcela_id TEXT NOT NULL, variable TEXT NOT NULL, valor TEXT NOT NULL, unidad TEXT, fecha TEXT NOT NULL, metodo_medicion TEXT, responsable TEXT, ciclo TEXT, etapa_fenologica_id INTEGER, PRIMARY KEY(usuario_id,id))',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS agronomica_cola (local_id TEXT PRIMARY KEY, usuario_id TEXT NOT NULL, mongo_id TEXT, operacion TEXT NOT NULL, datos_json TEXT, creado_en TEXT NOT NULL, error TEXT)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_agronomica_cola_usuario ON agronomica_cola(usuario_id, creado_en)',
    );
    return db;
  }

  Map<String, dynamic> _fila(
    String usuario,
    String id,
    InformacionAgronomicaModel m,
  ) => {'usuario_id': usuario, 'id': id, ...m.toJson()};
  Future<List<Map<String, dynamic>>> etapas() async {
    final db = await _db;
    await db.execute(
      'CREATE TABLE IF NOT EXISTS catalogos_etapas_fenologicas (id INTEGER PRIMARY KEY, codigo TEXT NOT NULL, nombre TEXT NOT NULL, descripcion TEXT)',
    );
    return db.query('catalogos_etapas_fenologicas', orderBy: 'id');
  }

  Future<void> guardarEtapas(List<Map<String, dynamic>> datos) async {
    final db = await _db;
    await etapas();
    await db.transaction((txn) async {
      await txn.delete('catalogos_etapas_fenologicas');
      for (final e in datos)
        await txn.insert(
          'catalogos_etapas_fenologicas',
          {
            'id': e['id'],
            'codigo': e['codigo'],
            'nombre': e['nombre'],
            'descripcion': e['descripcion'],
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
    });
  }

  Future<void> actualizarCache(
    String usuario,
    List<InformacionAgronomicaModel> datos,
  ) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete(
        'agronomica_cache',
        where: 'usuario_id = ?',
        whereArgs: [usuario],
      );
      for (final m in datos) {
        if (m.id != null && m.id!.isNotEmpty)
          await txn.insert('agronomica_cache', _fila(usuario, m.id!, m));
      }
    });
  }

  Future<List<InformacionAgronomicaModel>> listar(
    String usuario, {
    String? parcelaId,
    String? variable,
    String? ciclo,
  }) async {
    final db = await _db;
    final filas = await db.query(
      'agronomica_cache',
      where: 'usuario_id = ?',
      whereArgs: [usuario],
    );
    final mapa = <String, InformacionAgronomicaModel>{};
    for (final f in filas)
      mapa[f['id'].toString()] = InformacionAgronomicaModel.fromJson(f);
    final pendientes = await db.query(
      'agronomica_cola',
      where: 'usuario_id = ?',
      whereArgs: [usuario],
      orderBy: 'creado_en ASC, rowid ASC',
    );
    for (final f in pendientes) {
      final id = (f['mongo_id'] ?? f['local_id']).toString();
      if (f['operacion'] == 'delete') {
        mapa.remove(id);
        continue;
      }
      final datos = Map<String, dynamic>.from(
        jsonDecode(f['datos_json'] as String) as Map,
      );
      if (f['operacion'] == 'create') {
        mapa[id] = InformacionAgronomicaModel.fromJson({'id': id, ...datos});
      } else if (f['operacion'] == 'update' && mapa.containsKey(id)) {
        mapa[id] = InformacionAgronomicaModel.fromJson({
          'id': id,
          ...mapa[id]!.toJson(),
          ...datos,
        });
      }
    }
    return mapa.values
        .where(
          (m) =>
              (parcelaId == null || m.parcelaId == parcelaId) &&
              (variable == null || m.variable == variable) &&
              (ciclo == null || m.ciclo == ciclo),
        )
        .toList();
  }

  Future<void> crear(String usuario, InformacionAgronomicaModel m) async {
    final db = await _db;
    final id = 'local_${DateTime.now().microsecondsSinceEpoch}';
    await db.insert('agronomica_cola', {
      'local_id': id,
      'usuario_id': usuario,
      'operacion': 'create',
      'datos_json': jsonEncode(m.toJson()),
      'creado_en': DateTime.now().toIso8601String(),
    });
  }

  Future<void> actualizar(
    String usuario,
    String id,
    Map<String, dynamic> cambios,
  ) async {
    final db = await _db;
    final esLocal = id.startsWith('local_');
    if (esLocal) {
      final rows = await db.query(
        'agronomica_cola',
        where: 'local_id = ? AND usuario_id = ? AND operacion = ?',
        whereArgs: [id, usuario, 'create'],
      );
      if (rows.isEmpty) throw StateError('No existe el registro pendiente');
      final datos = Map<String, dynamic>.from(
        jsonDecode(rows.first['datos_json'] as String) as Map,
      )..addAll(cambios);
      await db.update(
        'agronomica_cola',
        {'datos_json': jsonEncode(datos)},
        where: 'local_id = ?',
        whereArgs: [id],
      );
      return;
    }
    final prev = await db.query(
      'agronomica_cola',
      where: 'usuario_id = ? AND mongo_id = ? AND operacion = ?',
      whereArgs: [usuario, id, 'update'],
    );
    if (prev.isNotEmpty) {
      final datos = Map<String, dynamic>.from(
        jsonDecode(prev.first['datos_json'] as String) as Map,
      )..addAll(cambios);
      await db.update(
        'agronomica_cola',
        {'datos_json': jsonEncode(datos)},
        where: 'local_id = ?',
        whereArgs: [prev.first['local_id']],
      );
    } else {
      final local = 'update_${DateTime.now().microsecondsSinceEpoch}';
      await db.insert('agronomica_cola', {
        'local_id': local,
        'usuario_id': usuario,
        'mongo_id': id,
        'operacion': 'update',
        'datos_json': jsonEncode(cambios),
        'creado_en': DateTime.now().toIso8601String(),
      });
    }
  }

  Future<void> eliminar(String usuario, String id) async {
    final db = await _db;
    if (id.startsWith('local_')) {
      await db.delete(
        'agronomica_cola',
        where: 'usuario_id = ? AND local_id = ? AND operacion = ?',
        whereArgs: [usuario, id, 'create'],
      );
      return;
    }
    await db.transaction((txn) async {
      await txn.delete(
        'agronomica_cola',
        where: 'usuario_id = ? AND mongo_id = ?',
        whereArgs: [usuario, id],
      );
      await txn.insert('agronomica_cola', {
        'local_id': 'delete_${DateTime.now().microsecondsSinceEpoch}',
        'usuario_id': usuario,
        'mongo_id': id,
        'operacion': 'delete',
        'creado_en': DateTime.now().toIso8601String(),
      });
    });
  }

  Future<int> pendientes(String usuario) async {
    final db = await _db;
    final r = await db.rawQuery(
      'SELECT COUNT(*) AS n FROM agronomica_cola WHERE usuario_id = ?',
      [usuario],
    );
    return r.first['n'] as int;
  }

  Future<void> sincronizar(String usuario, ApiService api) async {
    final db = await _db;
    final filas = await db.query(
      'agronomica_cola',
      where: 'usuario_id = ?',
      whereArgs: [usuario],
      orderBy: 'creado_en ASC, rowid ASC',
    );
    for (final fila in filas) {
      final id = fila['local_id'].toString();
      final mongoId = fila['mongo_id']?.toString();
      final op = fila['operacion'].toString();
      try {
        if (op == 'create') {
          final m = InformacionAgronomicaModel.fromJson(
            Map<String, dynamic>.from(
              jsonDecode(fila['datos_json'] as String) as Map,
            ),
          );
          await api.crearInformacionAgronomica(m);
        } else if (op == 'update') {
          final d = Map<String, dynamic>.from(
            jsonDecode(fila['datos_json'] as String) as Map,
          );
          await api.actualizarInformacionAgronomica(
            mongoId!,
            valor: d['valor'].toString(),
            unidad: d['unidad']?.toString(),
            fecha: d['fecha'].toString(),
            metodoMedicion: d['metodo_medicion']?.toString(),
            responsable: d['responsable']?.toString(),
            ciclo: d['ciclo']?.toString(),
            etapaFenologicaId: d['etapa_fenologica_id'] as int?,
          );
        } else if (op == 'delete') {
          await api.eliminarInformacionAgronomica(mongoId!);
        }
        await db.delete(
          'agronomica_cola',
          where: 'local_id = ? AND usuario_id = ?',
          whereArgs: [id, usuario],
        );
      } catch (e) {
        await db.update(
          'agronomica_cola',
          {'error': e.toString()},
          where: 'local_id = ?',
          whereArgs: [id],
        );
        break;
      }
    }
    if (await pendientes(usuario) == 0) {
      try {
        await actualizarCache(
          usuario,
          await api.obtenerInformacionAgronomica(),
        );
      } catch (_) {}
    }
  }
}
