import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/spot.dart';
import '../models/track_point.dart';

/// Accès SQLite local (spots et points de tracé).
///
/// Accès SQLite local. Le schéma est créé à l'ouverture.
/// Les méthodes de tracé (insert / lecture / suppression d'une sortie)
/// sont implémentées. Les méthodes des spots restent un squelette.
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

  Future<List<TrackPoint>> getTrackPoints(String outingId) async {
    final db = await database;
    final rows = await db.query(
      'track_points',
      where: 'outing_id = ?',
      whereArgs: [outingId],
      orderBy: 'recorded_at ASC',
    );
    return rows.map(TrackPoint.fromMap).toList();
  }

  Future<void> insertTrackPoint(TrackPoint point) async {
    final db = await database;
    await db.insert('track_points', point.toMap()..remove('id'));
  }

  Future<void> deleteOuting(String outingId) async {
    final db = await database;
    await db.delete(
      'track_points',
      where: 'outing_id = ?',
      whereArgs: [outingId],
    );
  }

  Future<void> close() async {
    final db = _db;
    _db = null;
    await db?.close();
  }
}
