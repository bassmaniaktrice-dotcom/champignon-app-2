import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/spot.dart';
import '../models/track_point.dart';

/// Accès SQLite local (spots et points de tracé).
///
/// Squelette : le schéma est créé à l'ouverture, les méthodes CRUD sont
/// déclarées. Le corps est volontairement minimal (listes vides / no-op)
/// tant que l'implémentation complète n'est pas branchée.
class DatabaseService {
  DatabaseService();

  static const _dbName = 'champignons.db';
  static const _dbVersion = 1;

  Database? _db;

  Future<Database> get database async {
    final existing = _db;
    if (existing != null) return existing;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(dir.path, _dbName);
    return openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE spots (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            latitude REAL NOT NULL,
            longitude REAL NOT NULL,
            photo_path TEXT,
            created_at TEXT NOT NULL,
            note TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE track_points (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            outing_id TEXT NOT NULL,
            latitude REAL NOT NULL,
            longitude REAL NOT NULL,
            recorded_at TEXT NOT NULL,
            accuracy_m REAL
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_track_points_outing ON track_points(outing_id)',
        );
      },
    );
  }

  /// TODO: `SELECT * FROM spots ORDER BY created_at DESC`.
  Future<List<Spot>> getAllSpots() async {
    // final db = await database;
    // final rows = await db.query('spots', orderBy: 'created_at DESC');
    // return rows.map(Spot.fromMap).toList();
    return const [];
  }

  /// TODO: `SELECT * FROM spots WHERE id = ?`.
  Future<Spot?> getSpotById(int id) async {
    return null;
  }

  /// TODO: `INSERT INTO spots` et renvoyer le spot avec son id.
  Future<Spot> insertSpot(Spot spot) async {
    // final db = await database;
    // final id = await db.insert('spots', spot.toMap()..remove('id'));
    // return spot.copyWith(id: id);
    return spot;
  }

  /// TODO: `DELETE FROM spots WHERE id = ?` (et supprimer le fichier photo).
  Future<void> deleteSpot(int id) async {}

  /// TODO: `SELECT * FROM track_points WHERE outing_id = ? ORDER BY recorded_at`.
  Future<List<TrackPoint>> getTrackPoints(String outingId) async {
    return const [];
  }

  /// TODO: `INSERT INTO track_points`.
  Future<void> insertTrackPoint(TrackPoint point) async {}

  /// TODO: supprimer tous les points d'une sortie.
  Future<void> deleteOuting(String outingId) async {}

  Future<void> close() async {
    final db = _db;
    _db = null;
    await db?.close();
  }
}
