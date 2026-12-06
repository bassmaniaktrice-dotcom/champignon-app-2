import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/spot.dart';
import '../models/track_point.dart';

/// Accès SQLite local (spots et points de tracé).
///
/// Le schéma est créé à l'ouverture de la base.
/// Spots (photo + GPS + date) et points de tracé sont implémentés.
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

  /// Tous les spots, du plus récent au plus ancien.
  Future<List<Spot>> getSpots() async {
    final db = await database;
    final rows = await db.query('spots', orderBy: 'created_at DESC');
    return rows.map(Spot.fromMap).toList();
  }

  /// Un spot par son identifiant, ou `null` s'il n'existe pas.
  Future<Spot?> getSpot(int id) async {
    final db = await database;
    final rows = await db.query(
      'spots',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Spot.fromMap(rows.first);
  }

  /// Ajoute un spot et renvoie le même spot avec son identifiant.
  Future<Spot> insertSpot(Spot spot) async {
    final db = await database;
    // On retire `id` : SQLite le fabrique tout seul (AUTOINCREMENT).
    final id = await db.insert('spots', spot.toMap()..remove('id'));
    return spot.copyWith(id: id);
  }

  /// Supprime le spot en base, puis son fichier photo.
  Future<void> deleteSpot(int id) async {
    final spot = await getSpot(id);
    final db = await database;
    await db.delete('spots', where: 'id = ?', whereArgs: [id]);

    // La ligne est partie : on efface maintenant la photo sur le téléphone.
    final photoPath = spot?.photoPath;
    if (photoPath != null) {
      try {
        final file = File(photoPath);
        if (await file.exists()) {
          await file.delete();
        }
      } on Exception {
        // Fichier déjà absent ou verrouillé : sans conséquence.
      }
    }
  }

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
