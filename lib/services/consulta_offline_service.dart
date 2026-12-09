import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class ConsultaOffline {
  static Future<T> conBase<T>(
    Future<T> Function(Database) accion,
    T vacio,
  ) async {
    final ruta = p.join(await getDatabasesPath(), 'Agromaiz.db');
    if (!await databaseExists(ruta)) return vacio;
    final db = await openDatabase(ruta);
    return await accion(db);
  }

  static Future<List<Map<String, dynamic>>> leer(String tabla) =>
      conBase((db) async {
        final existe = await db.rawQuery(
          "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
          [tabla],
        );
        if (existe.isEmpty) return <Map<String, dynamic>>[];
        return db.query(tabla);
      }, <Map<String, dynamic>>[]);
  static Map<String, dynamic> normalizar(Map<String, dynamic> fila) {
    final m = Map<String, dynamic>.from(fila);
    for (final k in [
      'activo',
      'presencia_maiz_nativo',
      'presencia_historica_maiz',
      'es_nativo',
    ]) {
      if (m[k] is int) m[k] = m[k] == 1;
    }
    return m;
  }

  static Future<List<T>> modelos<T>(
    String tabla,
    T Function(Map<String, dynamic>) parse,
  ) async {
    final salida = <T>[];
    for (final fila in await leer(tabla)) {
      try {
        salida.add(parse(normalizar(fila)));
      } catch (_) {}
    }
    return salida;
  }

  static Future<void> guardarMuestras(
    List<Map<String, dynamic>> muestras,
  ) async {
    await conBase<void>((db) async {
      await db.execute(
        'CREATE TABLE IF NOT EXISTS muestras_nutrimentales_offline (clave TEXT PRIMARY KEY, json TEXT NOT NULL)',
      );
      await db.transaction((txn) async {
        await txn.delete('muestras_nutrimentales_offline');
        for (final m in muestras) {
          final clave = (m['id'] ?? m['codigo_muestra'])?.toString();
          if (clave == null || clave.isEmpty) continue;
          await txn.insert(
            'muestras_nutrimentales_offline',
            {'clave': clave, 'json': jsonEncode(m)},
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      });
    }, null);
  }

  static Future<List<Map<String, dynamic>>> leerMuestras() async {
    final filas = await leer('muestras_nutrimentales_offline');
    return filas
        .map((r) => jsonDecode(r['json'] as String))
        .whereType<Map>()
        .map((m) => Map<String, dynamic>.from(m))
        .toList();
  }
}