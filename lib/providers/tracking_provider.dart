import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../models/track_point.dart';
import '../services/database_service.dart';
import '../services/location_service.dart';
import '../services/settings_service.dart';

/// Suivi GPS d'une sortie : démarre / arrête le flux et accumule le tracé.
class TrackingProvider extends ChangeNotifier {
  TrackingProvider({
    required LocationService location,
    required DatabaseService database,
    required SettingsService settings,
  })  : _location = location,
        _database = database,
        _settings = settings;

  final LocationService _location;
  final DatabaseService _database;
  final SettingsService _settings;

  final List<TrackPoint> _points = [];
  StreamSubscription<Position>? _subscription;
  String? _outingId;
  bool _running = false;
  String? _error;

  bool get isRunning => _running;
  List<TrackPoint> get points => List.unmodifiable(_points);
  String? get outingId => _outingId;
  String? get error => _error;

  /// Démarre une nouvelle sortie : permission, réglages, flux GPS.
  Future<void> start() async {
    if (_running) return;

    _error = null;
    notifyListeners();

    final allowed = await _location.ensurePermission();
    if (!allowed) {
      _error = await _permissionErrorMessage();
      notifyListeners();
      return;
    }

    final accuracy = await _settings.getAccuracy();
    final interval = await _settings.getIntervalSeconds();
    final distance = await _settings.getDistanceFilterMeters();

    _outingId = DateTime.now().millisecondsSinceEpoch.toString();
    _points.clear();
    _running = true;
    notifyListeners();

    _subscription = _location
        .watchPosition(
          accuracy: accuracy,
          intervalSeconds: interval,
          distanceFilterMeters: distance,
        )
        .listen(
          _onPosition,
          onError: _onStreamError,
          cancelOnError: true,
        );
  }

  /// Arrête le flux et fige le tracé de la sortie en cours.
  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
    _running = false;
    notifyListeners();
  }

  /// Efface le tracé en direct de la carte (après la sauvegarde de la sortie).
  /// Sans effet pendant un suivi en cours.
  void clearTrack() {
    if (_running) return;
    _points.clear();
    _outingId = null;
    notifyListeners();
  }

  Future<void> _onPosition(Position position) async {
    final outingId = _outingId;
    if (outingId == null || !_running) return;
    final point = TrackPoint(
      outingId: outingId,
      latitude: position.latitude,
      longitude: position.longitude,
      recordedAt: position.timestamp,
      accuracyMeters: position.accuracy,
    );
    _points.add(point);
    try {
      await _database.insertTrackPoint(point);
    } on Exception catch (error) {
      _error = 'Le point GPS n’a pas pu être enregistré. $error';
    }
    notifyListeners();
  }

  void _onStreamError(Object error, [StackTrace? stackTrace]) {
    _error = _streamErrorMessage(error);
    _running = false;
    _subscription = null;
    notifyListeners();
  }

  Future<String> _permissionErrorMessage() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return 'Le GPS est éteint. Active-le dans les réglages du téléphone, puis réessaie.';
    }
    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.deniedForever) {
      return 'La localisation a été refusée définitivement. Autorise-la dans les réglages de l’appli Champignons.';
    }
    return 'La localisation a été refusée. Sans cette autorisation, le suivi ne peut pas démarrer.';
  }

  String _streamErrorMessage(Object error) {
    if (error is LocationServiceDisabledException) {
      return 'Le GPS a été éteint pendant le suivi. Réactive-le pour continuer.';
    }
    if (error is PermissionDeniedException) {
      return 'La permission de localisation a été retirée pendant le suivi.';
    }
    if (error is TimeoutException) {
      return 'Le GPS n’a pas renvoyé de position à temps. Vérifie que tu es à l’extérieur, puis réessaie.';
    }
    return 'Le suivi GPS s’est interrompu. Réessaie dans un instant.';
  }
}
