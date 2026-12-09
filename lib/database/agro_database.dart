import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AgroDatabase {
  static final AgroDatabase instance = AgroDatabase._internal();

  static Database? _database;

  AgroDatabase._internal();

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDatabase();

    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();

    final path = join(databasePath, 'Agromaiz.db');

    return await openDatabase(
      path,
      version: 4,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 4) {
      await db.execute('''
        CREATE TABLE imagenes_germoplasma (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          germoplasma_id TEXT NOT NULL,
          usuario_id TEXT NOT NULL,
          ruta_archivo TEXT NOT NULL,
          nombre_archivo TEXT NOT NULL,
          subtipo TEXT,
          descripcion TEXT,
          fecha_creacion TEXT NOT NULL,
          peso_kb INTEGER,
          sincronizado INTEGER NOT NULL DEFAULT 0
        )
      ''');
      await db.execute('''
        CREATE INDEX idx_imagenes_germoplasma_pendientes
        ON imagenes_germoplasma(usuario_id, sincronizado)
      ''');
    }
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE parcelas_pendientes (
          id TEXT PRIMARY KEY,
          usuario_id TEXT NOT NULL,
          rol TEXT NOT NULL,
          nombre TEXT NOT NULL,
          superficie_ha REAL,
          sistema_manejo_id INTEGER,
          tenencia TEXT,
          topografia TEXT,
          productor_id TEXT,
          municipio_id INTEGER,
          poligono TEXT NOT NULL,
          densidad_plantas_ha REAL,
          observaciones_sitio TEXT,
          descripcion_ubicacion TEXT,
          latitud_centro REAL NOT NULL,
          longitud_centro REAL NOT NULL,
          creado_en TEXT NOT NULL,
          sincronizado INTEGER NOT NULL DEFAULT 0
        )
      ''');

      await db.execute('''
        CREATE INDEX idx_parcelas_pendientes_usuario
        ON parcelas_pendientes(usuario_id)
      ''');
    }

    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE productores_asignados_local (
          usuario_id TEXT NOT NULL,
          productor_id TEXT NOT NULL,
          nombres TEXT,
          apellido_paterno TEXT,
          apellido_materno TEXT,
          telefono TEXT,
          correo_electronico TEXT,
          PRIMARY KEY (usuario_id, productor_id)
        )
      ''');

      await db.execute('''
        CREATE INDEX idx_productores_asignados_usuario
        ON productores_asignados_local(usuario_id)
      ''');
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE imagenes_germoplasma (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        germoplasma_id TEXT NOT NULL,
        usuario_id TEXT NOT NULL,
        ruta_archivo TEXT NOT NULL,
        nombre_archivo TEXT NOT NULL,
        subtipo TEXT,
        descripcion TEXT,
        fecha_creacion TEXT NOT NULL,
        peso_kb INTEGER,
        sincronizado INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_imagenes_germoplasma_pendientes
      ON imagenes_germoplasma(usuario_id, sincronizado)
    ''');
    await db.execute('''
      CREATE TABLE usuarios (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sync_id TEXT NOT NULL UNIQUE,
        username TEXT NOT NULL UNIQUE,
        email TEXT NOT NULL,
        password TEXT NOT NULL,
        nombre_completo TEXT NOT NULL,
        rol TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        sincronizado INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE contenedores (
        id TEXT PRIMARY KEY,
        nombre TEXT NOT NULL,
        fecha_creacion TEXT NOT NULL,
        estado TEXT NOT NULL DEFAULT 'abierto',
        usuario_id TEXT NOT NULL,
        parcela_id TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE productores (
        id TEXT PRIMARY KEY,
        nombres TEXT NOT NULL,
        apellido_paterno TEXT,
        apellido_materno TEXT,
        telefono TEXT,
        correo_electronico TEXT,
        ubicacion_id TEXT,
        creado_en TEXT,
        actualizado_en TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE parcelas (
        id TEXT PRIMARY KEY,
        nombre TEXT,
        superficie_ha REAL,
        sistema_manejo_id INTEGER,
        tenencia TEXT,
        topografia TEXT,
        productor_id TEXT NOT NULL,
        ubicacion_id TEXT,
        poligono TEXT,
        densidad_plantas_ha INTEGER,
        observaciones_sitio TEXT,
        creado_en TEXT,
        actualizado_en TEXT,
        FOREIGN KEY (productor_id)
          REFERENCES productores(id)
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE parcelas_disponibles (
        id TEXT NOT NULL,
        usuario_id TEXT NOT NULL,
        nombre TEXT NOT NULL,
        productor_id TEXT,
        PRIMARY KEY (id, usuario_id)
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_parcelas_disponibles_usuario
      ON parcelas_disponibles(usuario_id)
    ''');

    await db.execute('''
      CREATE TABLE ubicaciones (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        parcela_id TEXT NOT NULL,
        ubicacion_id TEXT,
        orden INTEGER NOT NULL,
        latitud REAL NOT NULL,
        longitud REAL NOT NULL,
        altitud_m REAL,
        precision_gps REAL,
        tipo_ubicacion TEXT,
        descripcion TEXT,
        fecha_captura TEXT NOT NULL,
        sincronizado INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (parcela_id)
          REFERENCES parcelas(id)
          ON DELETE CASCADE,
        UNIQUE (parcela_id, orden)
      )
    ''');

    await db.execute('''
      CREATE TABLE imagenes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        contenedor_id TEXT,
        parcela_id TEXT NOT NULL,
        usuario_id TEXT NOT NULL,
        ruta_archivo TEXT NOT NULL,
        nombre_archivo TEXT NOT NULL,
        subtipo TEXT,
        descripcion TEXT,
        uuid_envio TEXT,
        latitud REAL NOT NULL,
        longitud REAL NOT NULL,
        altitud_m REAL,
        precision_gps REAL,
        fecha_creacion TEXT NOT NULL,
        peso_kb INTEGER,
        sincronizado INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (contenedor_id)
          REFERENCES contenedores(id)
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE parcelas_pendientes (
        id TEXT PRIMARY KEY,
        usuario_id TEXT NOT NULL,
        rol TEXT NOT NULL,
        nombre TEXT NOT NULL,
        superficie_ha REAL,
        sistema_manejo_id INTEGER,
        tenencia TEXT,
        topografia TEXT,
        productor_id TEXT,
        municipio_id INTEGER,
        poligono TEXT NOT NULL,
        densidad_plantas_ha REAL,
        observaciones_sitio TEXT,
        descripcion_ubicacion TEXT,
        latitud_centro REAL NOT NULL,
        longitud_centro REAL NOT NULL,
        creado_en TEXT NOT NULL,
        sincronizado INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_parcelas_pendientes_usuario
      ON parcelas_pendientes(usuario_id)
    ''');

    await db.execute('''
      CREATE TABLE productores_asignados_local (
        usuario_id TEXT NOT NULL,
        productor_id TEXT NOT NULL,
        nombres TEXT,
        apellido_paterno TEXT,
        apellido_materno TEXT,
        telefono TEXT,
        correo_electronico TEXT,
        PRIMARY KEY (usuario_id, productor_id)
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_productores_asignados_usuario
      ON productores_asignados_local(usuario_id)
    ''');
  }
}