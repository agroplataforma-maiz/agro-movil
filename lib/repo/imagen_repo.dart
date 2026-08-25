import 'package:sqflite/sqflite.dart';

import '../database/agro_database.dart';
import '../models/imagen_parcela_model.dart';

class ImagenRepository {
  final AgroDatabase _database =
      AgroDatabase.instance;

  Future<int> guardarImagen(ImagenParcelaModel imagen) async {
    final Database db =
        await _database.database;

    return await db.insert(
      'imagenes',
      imagen.toMap(),
      conflictAlgorithm:
          ConflictAlgorithm.replace,
    );
  }

  Future<List<ImagenParcelaModel>> obtenerImagenesPendientes() async {
    final Database db =
        await _database.database;

    final resultado = await db.query(
      'imagenes',
      where: 'sincronizado = ?',
      whereArgs: [0],
      orderBy: 'id ASC',
    );

    return resultado
        .map(
          (map) => ImagenParcelaModel.fromMap(map),
        )
        .toList();
  }

  Future<ImagenParcelaModel?> obtenerImagenPorId(
    int id,
  ) async {
    final Database db =
        await _database.database;

    final resultado = await db.query(
      'imagenes',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (resultado.isEmpty) {
      return null;
    }

    return ImagenParcelaModel.fromMap(
      resultado.first,
    );
  }

  Future<void> marcarComoSincronizada(
    int id,
  ) async {
    final Database db =
        await _database.database;

    await db.update(
      'imagenes',
      {
        'sincronizado': 1,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> eliminarImagen(
    int id,
  ) async {
    final Database db =
        await _database.database;

    await db.delete(
      'imagenes',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}