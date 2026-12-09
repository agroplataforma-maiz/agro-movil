import 'dart:convert';
import 'package:Agromaiz/database/agro_database.dart';
import 'package:sqflite/sqflite.dart';

class ComunidadPendienteRepo {
  Future<Database> _db() async {
    final db = await AgroDatabase.instance.database;
    await db.execute('''CREATE TABLE IF NOT EXISTS comunidades_pendientes (
      id_local TEXT PRIMARY KEY, usuario_id TEXT NOT NULL,
      comunidad_json TEXT NOT NULL, ubicacion_json TEXT NOT NULL,
      ubicacion_servidor_id TEXT, comunidad_servidor_id TEXT,
      estado TEXT NOT NULL DEFAULT 'pendiente',
      error TEXT, creado_en TEXT NOT NULL)''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_comunidades_pendientes_usuario ON comunidades_pendientes(usuario_id, estado)',
    );
    return db;
  }

  Future<void> guardar({
    required String idLocal,
    required String usuarioId,
    required Map<String, dynamic> comunidad,
    required Map<String, dynamic> ubicacion,
  }) async {
    final db = await _db();
    await db.insert('comunidades_pendientes', {
      'id_local': idLocal,
      'usuario_id': usuarioId,
      'comunidad_json': jsonEncode(comunidad),
      'ubicacion_json': jsonEncode(ubicacion),
      'estado': 'pendiente',
      'creado_en': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.abort);
  }

  Future<List<Map<String, dynamic>>> obtener(String usuarioId) async {
    final db = await _db();
    return db.query(
      'comunidades_pendientes',
      where: 'usuario_id = ? AND estado != ?',
      whereArgs: [usuarioId, 'sincronizado'],
      orderBy: 'creado_en DESC',
    );
  }

  Future<void> marcarUbicacion(String idLocal, String idServidor) async {
    final db = await _db();
    await db.update(
      'comunidades_pendientes',
      {'ubicacion_servidor_id': idServidor},
      where: 'id_local = ?',
      whereArgs: [idLocal],
    );
  }

  Future<void> marcarComunidad(String idLocal, String idServidor) async {
    final db = await _db();
    await db.update(
      'comunidades_pendientes',
      {
        'comunidad_servidor_id': idServidor,
        'estado': 'sincronizado',
        'error': null,
      },
      where: 'id_local = ?',
      whereArgs: [idLocal],
    );
  }

  Future<void> marcarError(String idLocal, String mensaje) async {
    final db = await _db();
    await db.update(
      'comunidades_pendientes',
      {'estado': 'pendiente', 'error': mensaje},
      where: 'id_local = ?',
      whereArgs: [idLocal],
    );
  }
}