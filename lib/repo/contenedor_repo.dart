import 'package:sqflite/sqflite.dart';
import '../database/agro_database.dart';
import '../models/contenedor_model.dart';

class ContenedorRepository {
  final AgroDatabase _database = AgroDatabase.instance;

  Future<void> guardarContenedor(
    ContenedorModel contenedor,
    String usuarioId,
  ) async {
    final Database db = await _database.database;

    final datos = Map<String, dynamic>.from(contenedor.toMap());

    datos['usuario_id'] = usuarioId;

    await db.insert(
      'contenedores',
      datos,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<ContenedorModel?> obtenerPorId(String id, String usuarioId) async {
    final Database db = await _database.database;

    final resultado = await db.query(
      'contenedores',
      where: 'id = ? AND usuario_id = ?',
      whereArgs: [id, usuarioId],
      limit: 1,
    );

    if (resultado.isEmpty) {
      return null;
    }

    return ContenedorModel.fromMap(resultado.first);
  }

  Future<List<ContenedorModel>> obtenerTodos(String usuarioId) async {
    final Database db = await _database.database;

    final resultado = await db.query(
      'contenedores',
      where: 'usuario_id = ?',
      whereArgs: [usuarioId],
      orderBy: 'fecha_creacion ASC',
    );

    return resultado.map((map) => ContenedorModel.fromMap(map)).toList();
  }

  Future<List<ContenedorModel>> obtenerPendientes(String usuarioId) async {
    final Database db = await _database.database;

    final resultado = await db.query(
      'contenedores',
      where: 'estado = ? AND usuario_id = ?',
      whereArgs: ['pendiente', usuarioId],
      orderBy: 'fecha_creacion ASC',
    );

    return resultado.map((map) => ContenedorModel.fromMap(map)).toList();
  }

  Future<void> actualizarEstado(
    String id,
    String estado,
    String usuarioId,
  ) async {
    final Database db = await _database.database;

    await db.update(
      'contenedores',
      {'estado': estado},
      where: 'id = ? AND usuario_id = ?',
      whereArgs: [id, usuarioId],
    );
  }

  Future<void> actualizarNombre(
    String id,
    String nombre,
    String usuarioId,
  ) async {
    final Database db = await _database.database;

    await db.update(
      'contenedores',
      {'nombre': nombre},
      where: 'id = ? AND usuario_id = ?',
      whereArgs: [id, usuarioId],
    );
  }

  Future<void> eliminarContenedor(String id, String usuarioId) async {
    final Database db = await _database.database;

    await db.transaction((txn) async {
      await txn.delete(
        'imagenes',
        where: 'contenedor_id = ? AND usuario_id = ?',
        whereArgs: [id, usuarioId],
      );

      await txn.delete(
        'contenedores',
        where: 'id = ? AND usuario_id = ?',
        whereArgs: [id, usuarioId],
      );
    });
  }
}