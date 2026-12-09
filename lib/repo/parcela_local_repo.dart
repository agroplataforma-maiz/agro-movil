import 'package:sqflite/sqflite.dart';
import '../database/agro_database.dart';
import '../models/parcela_local_model.dart';

class ParcelaLocalRepository {
  final AgroDatabase _database = AgroDatabase.instance;

  Future<void> guardarParcela(ParcelaLocalModel parcela) async {
    final db = await _database.database;

    await db.insert(
      'parcelas_disponibles',
      parcela.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> guardarParcelas(List<ParcelaLocalModel> parcelas) async {
    final db = await _database.database;

    final batch = db.batch();

    for (final parcela in parcelas) {
      batch.insert(
        'parcelas_disponibles',
        parcela.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
  }

  Future<List<ParcelaLocalModel>> obtenerParcelasUsuario(
    String usuarioId,
  ) async {
    final db = await _database.database;

    final resultado = await db.query(
      'parcelas_disponibles',
      where: 'usuario_id = ?',
      whereArgs: [usuarioId],
      orderBy: 'nombre ASC',
    );

    return resultado.map((map) => ParcelaLocalModel.fromMap(map)).toList();
  }

  Future<ParcelaLocalModel?> obtenerPorId(
    String parcelaId,
    String usuarioId,
  ) async {
    final db = await _database.database;

    final resultado = await db.query(
      'parcelas_disponibles',
      where: 'id = ? AND usuario_id = ?',
      whereArgs: [parcelaId, usuarioId],
      limit: 1,
    );

    if (resultado.isEmpty) {
      return null;
    }

    return ParcelaLocalModel.fromMap(resultado.first);
  }

  Future<void> eliminarParcelasUsuario(String usuarioId) async {
    final db = await _database.database;

    await db.delete(
      'parcelas_disponibles',
      where: 'usuario_id = ?',
      whereArgs: [usuarioId],
    );
  }

  Future<void> reemplazarParcelasUsuario(
    String usuarioId,
    List<ParcelaLocalModel> parcelas,
  ) async {
    final db = await _database.database;

    await db.transaction((txn) async {
      await txn.delete(
        'parcelas_disponibles',
        where: 'usuario_id = ?',
        whereArgs: [usuarioId],
      );

      final batch = txn.batch();

      for (final parcela in parcelas) {
        batch.insert(
          'parcelas_disponibles',
          parcela.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      await batch.commit(noResult: true);
    });
  }
}