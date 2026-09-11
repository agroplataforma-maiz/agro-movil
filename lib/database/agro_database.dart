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
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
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
      CREATE TABLE imagenes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        parcela_id TEXT NOT NULL,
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
        sincronizado INTEGER NOT NULL DEFAULT 0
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
        );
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
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS productores (
        id TEXT,
        nombres TEXT NOT NULL,
        apellido_paterno TEXT NOT NULL,
        apellido_materno TEXT,
        telefono TEXT,
        correo_electronico TEXT,
        usuario TEXT NOT NULL,
        contraseña TEXT NOT NULL
      );
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE usuarios ADD COLUMN sync_id TEXT');

      await db.execute('ALTER TABLE usuarios ADD COLUMN updated_at TEXT');

      await db.execute(
        'ALTER TABLE usuarios ADD COLUMN sincronizado INTEGER NOT NULL DEFAULT 0',
      );
    }

    if (oldVersion < 3) {
      await db.execute('''
      CREATE TABLE imagenes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        parcela_id TEXT NOT NULL,
        ruta_archivo TEXT NOT NULL,
        nombre_archivo TEXT NOT NULL,
        subtipo TEXT NOT NULL,
        descripcion TEXT NOT NULL,
        fecha_creacion TEXT NOT NULL,
        sincronizado INTEGER NOT NULL DEFAULT 0
      )
    ''');
    }
  }
}
