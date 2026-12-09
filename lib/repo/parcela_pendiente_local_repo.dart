import 'package:sqflite/sqflite.dart';
import 'package:Agromaiz/database/agro_database.dart';
import 'package:Agromaiz/models/parcela_pendiente_local_model.dart';

class ParcelaPendienteLocalRepository {
  final AgroDatabase _database = AgroDatabase.instance;

  Future<void> guardar(ParcelaPendienteLocalModel parcela) async {
    final db = await _database.database;

    await db.insert(
      'parcelas_pendientes',
      parcela.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> obtenerProductoresDisponibles(
    String usuarioId,
  ) async {
    final db = await _database.database;

    final rows = await db.query(
      'productores_asignados_local',
      columns: [
        'productor_id',
        'nombres',
        'apellido_paterno',
        'apellido_materno',
        'telefono',
        'correo_electronico',
      ],
      where: 'usuario_id = ?',
      whereArgs: [usuarioId],
      orderBy: 'nombres ASC, apellido_paterno ASC',
    );

    return rows
        .map(
          (row) => {
            'id': row['productor_id'],
            'nombres': row['nombres'],
            'apellido_paterno': row['apellido_paterno'],
            'apellido_materno': row['apellido_materno'],
            'telefono': row['telefono'],
            'correo_electronico': row['correo_electronico'],
          },
        )
        .toList();
  }

  Future<void> guardarProductoresDisponibles(
    String usuarioId,
    List<Map<String, dynamic>> productores,
  ) async {
    final db = await _database.database;

    await db.transaction((txn) async {
      await txn.delete(
        'productores_asignados_local',
        where: 'usuario_id = ?',
        whereArgs: [usuarioId],
      );

      for (final productor in productores) {
        final id = productor['id']?.toString();

        if (id == null || id.isEmpty) {
          continue;
        }

        await txn.insert(
          'productores_asignados_local',
          {
            'usuario_id': usuarioId,
            'productor_id': id,
            'nombres': productor['nombres']?.toString(),
            'apellido_paterno': productor['apellido_paterno']?.toString(),
            'apellido_materno': productor['apellido_materno']?.toString(),
            'telefono': productor['telefono']?.toString(),
            'correo_electronico': productor['correo_electronico']?.toString(),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<List<ParcelaPendienteLocalModel>> obtenerPendientes(
    String usuarioId,
  ) async {
    final db = await _database.database;

    final rows = await db.query(
      'parcelas_pendientes',
      where: 'usuario_id = ? AND sincronizado = 0',
      whereArgs: [usuarioId],
      orderBy: 'creado_en DESC',
    );

    return rows.map(ParcelaPendienteLocalModel.fromMap).toList();
  }

  Future<void> eliminar(String parcelaId, String usuarioId) async {
    final db = await _database.database;

    await db.delete(
      'parcelas_pendientes',
      where: 'id = ? AND usuario_id = ?',
      whereArgs: [parcelaId, usuarioId],
    );
  }
}
