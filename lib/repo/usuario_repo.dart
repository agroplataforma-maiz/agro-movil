import 'package:sqflite/sqflite.dart';
import '../database/agro_database.dart';
import '../models/usuario_model.dart';

class UsuarioRepo {
  final AgroDatabase _database = AgroDatabase.instance;

  Future<int> insertarUsuario(Usuario usuario) async {
    final db = await _database.database;

    return await db.insert(
      'usuarios',
      usuario.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<Usuario?> obtenerPorUsername(String username) async {
    final db = await _database.database;

    final resultado = await db.query(
      'usuarios',
      where: 'username = ?',
      whereArgs: [username],
      limit: 1,
    );

    if (resultado.isEmpty) {
      return null;
    }

    return Usuario.fromMap(resultado.first);
  }

  Future<List<Usuario>> obtenerUsuarios() async {
    final db = await _database.database;

    final resultado = await db.query('usuarios', orderBy: 'id DESC');

    return resultado.map((map) => Usuario.fromMap(map)).toList();
  }

  Future<bool> existeUsername(String username) async {
    final db = await _database.database;

    final resultado = await db.query(
      'usuarios',
      columns: ['id'],
      where: 'username = ?',
      whereArgs: [username],
      limit: 1,
    );

    return resultado.isNotEmpty;
  }

  Future<List<Usuario>> obtenerPendientes() async {
    final db = await _database.database;

    final resultado = await db.query(
      'usuarios',
      where: 'sincronizado = ?',
      whereArgs: [0],
    );

    return resultado.map((map) => Usuario.fromMap(map)).toList();
  }

  Future<void> marcarComoSincronizado(String syncId) async {
    final db = await _database.database;

    await db.update(
      'usuarios',
      {'sincronizado': 1},
      where: 'sync_id = ?',
      whereArgs: [syncId],
    );
  }

  Future<Usuario?> obtenerPorCredenciales(
    String username,
    String password,
  ) async {
    final db = await _database.database;

    final resultado = await db.query(
      'usuarios',
      where: 'username = ? AND password = ?',
      whereArgs: [username, password],
      limit: 1,
    );

    if (resultado.isEmpty) {
      return null;
    }

    return Usuario.fromMap(resultado.first);
  }

  Future<void> actualizarUsuario(Usuario usuario) async {
    final db = await _database.database;

    final datos = usuario.toMap();

    datos.remove('id');

    await db.update(
      'usuarios',
      datos,
      where: 'sync_id = ?',
      whereArgs: [usuario.syncId],
    );
  }

  Future<Usuario?> obtenerPorSyncId(String syncId) async {
    final db = await _database.database;

    final resultado = await db.query(
      'usuarios',
      where: 'sync_id = ?',
      whereArgs: [syncId],
      limit: 1,
    );

    if (resultado.isEmpty) {
      return null;
    }

    return Usuario.fromMap(resultado.first);
  }

  Future<void> actualizarPasswordPorSyncId(
    String syncId,
    String passwordNueva,
  ) async {
    final db = await _database.database;

    await db.update(
      'usuarios',
      {'password': passwordNueva, 'sincronizado': 1},
      where: 'sync_id = ?',
      whereArgs: [syncId],
    );
  }

  Future<int> guardarOActualizarUsuario(Usuario usuario) async {
    final db = await _database.database;

    final datos = usuario.toMap();

    datos.remove('id');

    final actualizado = await db.update(
      'usuarios',
      datos,
      where: 'username = ?',
      whereArgs: [usuario.username],
    );

    if (actualizado > 0) {
      final existente = await db.query(
        'usuarios',
        columns: ['id'],
        where: 'username = ?',
        whereArgs: [usuario.username],
        limit: 1,
      );

      if (existente.isNotEmpty) {
        return existente.first['id'] as int;
      }
    }

    return await db.insert(
      'usuarios',
      datos,
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }
}