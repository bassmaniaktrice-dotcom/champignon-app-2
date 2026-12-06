import 'package:flutter/foundation.dart';

import '../models/spot.dart';
import '../services/database_service.dart';
import '../services/location_service.dart';
import '../services/photo_service.dart';

/// Résultat de « créer un spot » : l'écran affiche [message] dans un
/// SnackBar. [spot] est rempli seulement si la création a réussi.
class SpotCreationResult {
  const SpotCreationResult({required this.message, this.spot});

  final String message;
  final Spot? spot;

  bool get created => spot != null;
}

/// Liste des spots et création d'un nouveau spot (photo + GPS + date).
///
/// Même structure que [TrackingProvider] : les services font le travail,
/// le provider enchaîne les étapes et prévient l'écran (notifyListeners).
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
  bool _creating = false;
  String? _error;

  List<Spot> get spots => _spots;
  bool get loading => _loading;

  /// `true` pendant la création d'un spot (photo + GPS + enregistrement).
  bool get creating => _creating;

  /// Erreur de chargement de la liste (pas celle de la création).
  String? get error => _error;

  /// Charge les spots depuis SQLite (appelé au démarrage de l'appli).
  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _spots = await _database.getSpots();
    } on Exception {
      _error = 'Impossible de charger les spots.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Crée un spot : GPS autorisé → photo → position → copie → base.
  ///
  /// Ne lance jamais d'exception : tout problème devient un message
  /// en français dans le résultat.
  Future<SpotCreationResult> createSpotFromPhoto() async {
    if (_creating) {
      return const SpotCreationResult(message: 'Un spot est déjà en cours…');
    }
    _creating = true;
    notifyListeners();

    String? savedPhotoPath;
    try {
      // Étape 1 : on vérifie le GPS et la permission AVANT la photo,
      // pour ne pas prendre une photo qu'on ne pourrait pas placer.
      final allowed = await _location.ensurePermission();
      if (!allowed) {
        return SpotCreationResult(
          message: await _location.permissionProblemMessage(),
        );
      }

      // Étape 2 : l'appareil photo. `null` = l'utilisateur a annulé.
      final tempPath = await _photos.takePicture();
      if (tempPath == null) {
        return const SpotCreationResult(
          message: 'Photo annulée, aucun spot créé.',
        );
      }

      // Étape 3 : la position GPS (on abandonne après 20 secondes).
      final position = await _location
          .getCurrentPosition()
          .timeout(const Duration(seconds: 20), onTimeout: () => null);
      if (position == null) {
        await _photos.deleteFile(tempPath);
        return const SpotCreationResult(
          message: 'Position GPS introuvable. Va à l’extérieur et réessaie.',
        );
      }

      // Étape 4 : on copie la photo dans le dossier de l'appli.
      savedPhotoPath = await _photos.saveToAppDir(tempPath);
      await _photos.deleteFile(tempPath); // le fichier temporaire ne sert plus

      // Étape 5 : on enregistre le spot dans SQLite.
      final spot = await _database.insertSpot(
        Spot(
          latitude: position.latitude,
          longitude: position.longitude,
          photoPath: savedPhotoPath,
          createdAt: DateTime.now(),
        ),
      );

      // Étape 6 : on l'ajoute en tête de liste (carte et liste se mettent
      // à jour grâce à notifyListeners dans le `finally`).
      _spots = [spot, ..._spots];
      return SpotCreationResult(message: 'Spot enregistré.', spot: spot);
    } on PhotoException catch (error) {
      return SpotCreationResult(message: error.message);
    } on Exception {
      // Échec de la base : on retire la photo copiée pour ne rien laisser traîner.
      if (savedPhotoPath != null) {
        await _photos.deleteFile(savedPhotoPath);
      }
      return const SpotCreationResult(
        message: 'Le spot n’a pas pu être enregistré. Réessaie.',
      );
    } finally {
      _creating = false;
      notifyListeners();
    }
  }

  /// Supprime le spot (ligne SQLite + fichier photo). Renvoie `false` si échec.
  Future<bool> remove(Spot spot) async {
    final id = spot.id;
    if (id == null) return false;
    try {
      await _database.deleteSpot(id);
      _spots = _spots.where((s) => s.id != id).toList();
      notifyListeners();
      return true;
    } on Exception {
      return false;
    }
  }
}
