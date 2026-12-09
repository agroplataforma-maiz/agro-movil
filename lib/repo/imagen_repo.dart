import 'package:sqflite/sqflite.dart';
import '../database/agro_database.dart';
import '../models/imagen_parcela_model.dart';

class ImagenRepository {
  final AgroDatabase _database = AgroDatabase.instance;

  Future<int> guardarImagen(ImagenParcelaModel imagen, String usuarioId) async {
    final Database db = await _database.database;

    final datos = Map<String, dynamic>.from(imagen.toMap());

    datos['usuario_id'] = usuarioId;

    return await db.insert(
      'imagenes',
      datos,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<ImagenParcelaModel>> obtenerImagenesPendientes(
    String usuarioId,
  ) async {
    final Database db = await _database.database;

    final resultado = await db.query(
      'imagenes',
      where: 'sincronizado = ? AND usuario_id = ?',
      whereArgs: [0, usuarioId],
      orderBy: 'id ASC',
    );

    return resultado.map((map) => ImagenParcelaModel.fromMap(map)).toList();
  }

  Future<List<ImagenParcelaModel>> obtenerImagenesPorContenedor(
    String contenedorId,
    String usuarioId,
  ) async {
    final Database db = await _database.database;

    final resultado = await db.query(
      'imagenes',
      where: 'contenedor_id = ? AND usuario_id = ?',
      whereArgs: [contenedorId, usuarioId],
      orderBy: 'id DESC',
    );

    return resultado.map((map) => ImagenParcelaModel.fromMap(map)).toList();
  }

  Future<List<ImagenParcelaModel>> obtenerPendientesPorContenedor(
    String contenedorId,
    String usuarioId,
  ) async {
    final Database db = await _database.database;

    final resultado = await db.query(
      'imagenes',
      where: 'contenedor_id = ? AND sincronizado = ? AND usuario_id = ?',
      whereArgs: [contenedorId, 0, usuarioId],
      orderBy: 'id DESC',
    );

    return resultado.map((map) => ImagenParcelaModel.fromMap(map)).toList();
  }

  Future<int> contarImagenesPorContenedor(
    String contenedorId,
    String usuarioId,
  ) async {
    final Database db = await _database.database;

    final resultado = await db.rawQuery(
      '''
      SELECT COUNT(*) AS total
      FROM imagenes
      WHERE contenedor_id = ?
        AND usuario_id = ?
      ''',
      [contenedorId, usuarioId],
    );

    return Sqflite.firstIntValue(resultado) ?? 0;
  }

  Future<ImagenParcelaModel?> obtenerImagenPorId(
    int id,
    String usuarioId,
  ) async {
    final Database db = await _database.database;

    final resultado = await db.query(
      'imagenes',
      where: 'id = ? AND usuario_id = ?',
      whereArgs: [id, usuarioId],
      limit: 1,
    );

    if (resultado.isEmpty) {
      return null;
    }

    return ImagenParcelaModel.fromMap(resultado.first);
  }

  Future<void> marcarComoSincronizada(int id, String usuarioId) async {
    final Database db = await _database.database;

    await db.update(
      'imagenes',
      {'sincronizado': 1},
      where: 'id = ? AND usuario_id = ?',
      whereArgs: [id, usuarioId],
    );
  }

  Future<void> eliminarImagen(int id, String usuarioId) async {
    final Database db = await _database.database;

    await db.delete(
      'imagenes',
      where: 'id = ? AND usuario_id = ?',
      whereArgs: [id, usuarioId],
    );
  }

  Future<void> eliminarImagenesPorContenedor(
    String contenedorId,
    String usuarioId,
  ) async {
    final Database db = await _database.database;

    await db.delete(
      'imagenes',
      where: 'contenedor_id = ? AND usuario_id = ?',
      whereArgs: [contenedorId, usuarioId],
    );
  }

  Future<void> actualizarContenedorDeImagen(
    int imagenId,
    String contenedorId,
    String usuarioId,
  ) async {
    final Database db = await _database.database;

    await db.update(
      'imagenes',
      {'contenedor_id': contenedorId},
      where: 'id = ? AND usuario_id = ?',
      whereArgs: [imagenId, usuarioId],
    );
  }
}
