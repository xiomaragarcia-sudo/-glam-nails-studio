import 'package:material_ui/material_ui.dart' show ValueNotifier;
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../core/theme.dart';

/// Punto único de acceso a la base de datos local SQLite (patrón Singleton).
///
/// Modelo relacional:
///   clientas (1) ──< citas >── (1) servicios
///   ajustes: tabla clave/valor para preferencias de la app.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const _nombreBD = 'glam_nails.db';
  static const _version = 2;

  Database? _db;

  /// Se incrementa cada vez que cambian los datos, para que las pantallas se refresquen.
  final cambios = ValueNotifier<int>(0);
  void notificar() => cambios.value++;

  Future<Database> get database async => _db ??= await _abrir();

  Future<Database> _abrir() async {
    final ruta = join(await getDatabasesPath(), _nombreBD);
    return openDatabase(
      ruta,
      version: _version,
      onConfigure: (db) =>
          db.execute('PRAGMA foreign_keys = ON'), // activa las llaves foráneas
      onCreate: _crear,
      onUpgrade: _migrar,
    );
  }

  Future<void> _crear(Database db, int version) async {
    await db.execute('''
      CREATE TABLE clientas (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre     TEXT NOT NULL,
        telefono   TEXT NOT NULL UNIQUE,
        notas      TEXT,
        creado_en  TEXT NOT NULL
      )''');

    await db.execute('''
      CREATE TABLE servicios (
        id           INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre       TEXT    NOT NULL UNIQUE,
        descripcion  TEXT,
        precio       REAL    NOT NULL CHECK (precio > 0),
        duracion     INTEGER NOT NULL CHECK (duracion > 0),
        color        INTEGER NOT NULL,
        icono        INTEGER NOT NULL DEFAULT 0,
        activo       INTEGER NOT NULL DEFAULT 1
      )''');

    await db.execute('''
      CREATE TABLE citas (
        id           INTEGER PRIMARY KEY AUTOINCREMENT,
        clienta_id   INTEGER NOT NULL REFERENCES clientas(id) ON DELETE CASCADE,
        servicio_id  INTEGER NOT NULL REFERENCES servicios(id) ON DELETE RESTRICT,
        fecha        TEXT    NOT NULL,
        hora         TEXT    NOT NULL,
        duracion     INTEGER NOT NULL,
        precio       REAL    NOT NULL,
        estado       TEXT    NOT NULL DEFAULT 'Pendiente'
                     CHECK (estado IN ('Pendiente','Atendida','Cancelada')),
        notas        TEXT
      )''');
    await db.execute('CREATE INDEX idx_citas_fecha ON citas(fecha, hora)');

    await db.execute('''
      CREATE TABLE ajustes (
        clave  TEXT PRIMARY KEY,
        valor  TEXT NOT NULL
      )''');

    await _sembrarServicios(db);
  }

  /// Migración desde la versión 1 (una sola tabla "citas" sin relaciones).
  Future<void> _migrar(Database db, int anterior, int nueva) async {
    if (anterior < 2) {
      await db.execute('DROP TABLE IF EXISTS citas');
      await _crear(db, nueva);
    }
  }

  /// Catálogo inicial de servicios (se inserta en una sola transacción con batch).
  Future<void> _sembrarServicios(DatabaseExecutor db) async {
    final batch = db.batch();
    const datos = [
      [
        'Manicure clásica',
        'Limado, cutícula, hidratación y esmaltado tradicional.',
        30.0,
        45,
        0,
      ],
      [
        'Uñas de gel',
        'Extensión o refuerzo con gel y acabado de alto brillo.',
        65.0,
        90,
        3,
      ],
      [
        'Uñas acrílicas',
        'Extensión con acrílico, forma a elección.',
        85.0,
        120,
        5,
      ],
      [
        'Esmaltado semipermanente',
        'Color de larga duración (hasta 3 semanas).',
        45.0,
        60,
        4,
      ],
      [
        'Pedicure spa',
        'Exfoliación, masaje relajante y esmaltado.',
        50.0,
        60,
        2,
      ],
      [
        'Nail art',
        'Diseño personalizado por uña: líneas, flores, pedrería.',
        25.0,
        30,
        1,
      ],
    ];
    for (var i = 0; i < datos.length; i++) {
      final d = datos[i];
      batch.insert('servicios', {
        'nombre': d[0],
        'descripcion': d[1],
        'precio': d[2],
        'duracion': d[3],
        'color': AppColors.servicios[i % AppColors.servicios.length],
        'icono': d[4],
        'activo': 1,
      });
    }
    await batch.commit(noResult: true);
  }

  /// Borra todo y deja la base como recién instalada (usado en Ajustes).
  Future<void> restablecer() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('citas');
      await txn.delete('clientas');
      await txn.delete('servicios');
      await txn.delete('sqlite_sequence');
      await _sembrarServicios(txn);
    });
    notificar();
  }
}
