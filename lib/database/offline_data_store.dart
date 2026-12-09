import 'package:sqflite/sqflite.dart';

class OfflineDataStore {
  OfflineDataStore(this.db);
  final Database db;

  Future<void> ensureTables() async {
    const statements = <String>[
      'CREATE TABLE IF NOT EXISTS catalogos_tipos_comunidad (tipo TEXT PRIMARY KEY)',
      'CREATE TABLE IF NOT EXISTS catalogos_etapas_fenologicas (id INTEGER PRIMARY KEY, codigo TEXT NOT NULL, nombre TEXT NOT NULL, descripcion TEXT)',
      'CREATE TABLE IF NOT EXISTS catalogos_raza_maiz (id INTEGER PRIMARY KEY, nombre TEXT NOT NULL)',
      'CREATE TABLE IF NOT EXISTS catalogos_color_grano (id INTEGER PRIMARY KEY, nombre TEXT NOT NULL, descripcion TEXT, es_nativo INTEGER, creado_en TEXT, actualizado_en TEXT)',
      'CREATE TABLE IF NOT EXISTS catalogos_estado_conservacion (id INTEGER PRIMARY KEY, nombre TEXT NOT NULL, descripcion TEXT, nivel_riesgo INTEGER, creado_en TEXT, actualizado_en TEXT)',
      'CREATE TABLE IF NOT EXISTS productores_offline (id TEXT PRIMARY KEY, nombres TEXT NOT NULL, apellido_paterno TEXT, apellido_materno TEXT, fecha_nacimiento TEXT, genero TEXT, estado_civil TEXT, anios_experiencia INTEGER, telefono TEXT, correo_electronico TEXT, tipo_productor_id INTEGER, comunidad_id TEXT, municipio_id INTEGER, localidad_id INTEGER, ubicacion_id TEXT, user_id TEXT, username TEXT)',
      'CREATE TABLE IF NOT EXISTS comunidades_offline (id TEXT PRIMARY KEY, nombre TEXT NOT NULL, nombre_lengua_orig TEXT, tipo TEXT, municipio_id INTEGER, ubicacion_id TEXT, presencia_maiz_nativo INTEGER DEFAULT 0, presencia_historica_maiz INTEGER DEFAULT 0, diversidad_ecologica_score INTEGER, riqueza_cultural_score INTEGER, prioridad_muestreo TEXT, poblacion_total INTEGER, num_localidades INTEGER, fuente TEXT, activo INTEGER DEFAULT 1)',
      'CREATE TABLE IF NOT EXISTS municipios_offline (id INTEGER PRIMARY KEY, nombre TEXT NOT NULL)',
      'CREATE TABLE IF NOT EXISTS ubicaciones_offline (id TEXT PRIMARY KEY, nombre TEXT NOT NULL, tipo_ubicacion TEXT, descripcion TEXT, latitud REAL NOT NULL DEFAULT 0, longitud REAL NOT NULL DEFAULT 0, altitud_m REAL, altitud_fuente TEXT, precision_gps REAL, municipio_id INTEGER, sistema_referencia TEXT, fuente_captura_id INTEGER, tags_json TEXT, activo INTEGER DEFAULT 1, creado_en TEXT, actualizado_en TEXT, geom TEXT)',
      'CREATE TABLE IF NOT EXISTS parcelas_offline (id TEXT PRIMARY KEY, nombre TEXT, superficie_ha REAL, sistema_manejo_id INTEGER, tenencia TEXT, topografia TEXT, productor_id TEXT NOT NULL, ubicacion_id TEXT, poligono TEXT, densidad_plantas_ha INTEGER, observaciones_sitio TEXT, creado_en TEXT, actualizado_en TEXT)',
      'CREATE TABLE IF NOT EXISTS germoplasmas_offline (id TEXT PRIMARY KEY, identificador TEXT, codigo_accesion TEXT, nombre_local TEXT, nombre_asignado_productor TEXT, nombre_lengua_orig TEXT, raza_id INTEGER, color_grano_id INTEGER, ciclo_vegetativo TEXT, duracion_dias INTEGER, estado_conservacion_id INTEGER, origen_muestra_id INTEGER, comunidad_id TEXT, ubicacion_id TEXT, tecnico_id TEXT, productor_id TEXT, fuente_id INTEGER, notas TEXT, estado TEXT, fecha_registro TEXT)',
      'CREATE TABLE IF NOT EXISTS offline_sync_status (clave TEXT PRIMARY KEY, cantidad INTEGER NOT NULL DEFAULT 0, sincronizado_en TEXT)',
    ];
    for (final sql in statements) {
      await db.execute(sql);
    }
  }

  static const Set<String> _tablasPermitidas = {
    'catalogos_tipos_comunidad',
    'catalogos_etapas_fenologicas',
    'catalogos_raza_maiz',
    'catalogos_color_grano',
    'catalogos_estado_conservacion',
    'productores_offline',
    'comunidades_offline',
    'municipios_offline',
    'ubicaciones_offline',
    'parcelas_offline',
    'germoplasmas_offline',
  };

  Future<void> guardarLista({
    required String tabla,
    required List<Map<String, dynamic>> filas,
  }) async {
    if (!_tablasPermitidas.contains(tabla)) {
      throw ArgumentError('Tabla offline no permitida: $tabla');
    }
    await db.transaction((txn) async {
      await txn.delete(tabla);
      for (final original in filas) {
        final fila = Map<String, dynamic>.from(original);
        for (final e in fila.entries.toList()) {
          final value = e.value;
          if (value is bool) fila[e.key] = value ? 1 : 0;
          if (value is List || value is Map) fila[e.key] = value.toString();
        }
        await txn.insert(
          tabla,
          fila,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await txn.insert('offline_sync_status', {
        'clave': tabla,
        'cantidad': filas.length,
        'sincronizado_en': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  Future<int> cantidad(String tabla) async {
    if (!_tablasPermitidas.contains(tabla)) {
      throw ArgumentError('Tabla offline no permitida: $tabla');
    }
    final rows = await db.rawQuery('SELECT COUNT(*) AS total FROM $tabla');
    return (rows.first['total'] as int?) ?? 0;
  }
}
