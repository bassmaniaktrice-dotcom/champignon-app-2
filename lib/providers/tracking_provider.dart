// ignore_for_file: unused_field, unused_element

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

  /// TODO: générer un outingId, demander la permission, souscrire au flux
  /// GPS, enregistrer chaque point en base et notifier pour redessiner
  /// la ligne sur la carte.
  Future<void> start() async {
    if (_running) return;
    _error = 'Le suivi GPS n’est pas encore branché (squelette).';
    notifyListeners();
    // final ok = await _location.ensurePermission();
    // if (!ok) { _error = 'Localisation refusée ou GPS éteint.'; notifyListeners(); return; }
    // final accuracy = await _settings.getAccuracy();
    // final interval = await _settings.getIntervalSeconds();
    // final distance = await _settings.getDistanceFilterMeters();
    // _outingId = DateTime.now().millisecondsSinceEpoch.toString();
    // _points.clear();
    // _running = true;
    // notifyListeners();
    // _subscription = _location.watchPosition(
    //   accuracy: accuracy,
    //   intervalSeconds: interval,
    //   distanceFilterMeters: distance,
    // ).listen(_onPosition, onError: (e) { _error = e.toString(); notifyListeners(); });
  }

  /// TODO: annuler l'abonnement et figer le tracé de la sortie.
  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
    _running = false;
    notifyListeners();
  }

  Future<void> _onPosition(Position position) async {
    final outingId = _outingId;
    if (outingId == null) return;
    final point = TrackPoint(
      outingId: outingId,
      latitude: position.latitude,
      longitude: position.longitude,
      recordedAt: position.timestamp,
      accuracyMeters: position.accuracy,
    );
    _points.add(point);
    await _database.insertTrackPoint(point);
    notifyListeners();
  }
}
