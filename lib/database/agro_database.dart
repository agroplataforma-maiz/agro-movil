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
      version: 3,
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
        subtipo TEXT NOT NULL,
        descripcion TEXT NOT NULL,
        fecha_creacion TEXT NOT NULL,
        sincronizado INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

Future<void> _onUpgrade(
  Database db,
  int oldVersion,
  int newVersion,
) async {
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
