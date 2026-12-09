import 'package:sqflite/sqflite.dart';
import '../database/agro_database.dart';
import '../models/imagen_germoplasma_model.dart';

class ImagenGermoplasmaRepository {
  Future<int> guardar(ImagenGermoplasmaModel imagen) async {
    final db = await AgroDatabase.instance.database;
    return db.insert(
      'imagenes_germoplasma',
      imagen.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<ImagenGermoplasmaModel>> obtenerPendientes(
    String usuarioId,
  ) async {
    final db = await AgroDatabase.instance.database;
    final rows = await db.query(
      'imagenes_germoplasma',
      where: 'usuario_id = ? AND sincronizado = 0',
      whereArgs: [usuarioId],
      orderBy: 'id ASC',
    );
    return rows.map(ImagenGermoplasmaModel.fromMap).toList();
  }

  Future<void> eliminar(int id) async {
    final db = await AgroDatabase.instance.database;
    await db.delete('imagenes_germoplasma', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> eliminarPorGermoplasma(String germoplasmaId) async {
    final db = await AgroDatabase.instance.database;
    await db.delete(
      'imagenes_germoplasma',
      where: 'germoplasma_id = ?',
      whereArgs: [germoplasmaId],
    );
  }
}