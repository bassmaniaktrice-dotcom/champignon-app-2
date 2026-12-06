// ignore_for_file: unused_field, unused_element

import 'package:flutter/foundation.dart';

import '../models/spot.dart';
import '../services/database_service.dart';
import '../services/location_service.dart';
import '../services/photo_service.dart';

/// Liste des spots et création d'un nouveau spot (photo + GPS + date).
class SpotsProvider extends ChangeNotifier {
  SpotsProvider({
    required DatabaseService database,
    required LocationService location,
    required PhotoService photos,
  })  : _database = database,
        _location = location,
        _photos = photos;

  final DatabaseService _database;
  final LocationService _location;
  final PhotoService _photos;

  List<Spot> _spots = const [];
  bool _loading = false;
  String? _error;

  List<Spot> get spots => _spots;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _spots = await _database.getAllSpots();
    } catch (e) {
      _error = 'Impossible de charger les spots.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// TODO: demander les permissions, prendre une photo, lire le GPS,
  /// enregistrer le fichier, insérer le spot en base, puis recharger.
  Future<bool> createSpotFromPhoto() async {
    // final allowed = await _location.ensurePermission();
    // final photo = await _photos.takePicture();
    // final saved = photo == null ? null : await _photos.saveToAppDir(photo);
    // final position = await _location.getCurrentPosition();
    // if (position == null) return false;
    // final spot = Spot(
    //   latitude: position.latitude,
    //   longitude: position.longitude,
    //   photoPath: saved,
    //   createdAt: DateTime.now(),
    // );
    // await _database.insertSpot(spot);
    // await load();
    return false;
  }

  /// TODO: supprimer le spot et son fichier photo.
  Future<void> remove(Spot spot) async {
    if (spot.id == null) return;
    await _database.deleteSpot(spot.id!);
    await load();
  }
}
