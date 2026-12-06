import 'package:flutter/foundation.dart';

import '../models/gps_accuracy.dart';
import '../services/settings_service.dart';
import '../services/tile_cache_service.dart';

/// Réglages de précision GPS, d'intervalle, et actions sur le cache de tuiles.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider({
    required SettingsService settings,
    required TileCacheService tileCache,
  })  : _settings = settings,
        _tileCache = tileCache;

  final SettingsService _settings;
  final TileCacheService _tileCache;

  GpsAccuracySetting _accuracy = GpsAccuracySetting.high;
  int _intervalSeconds = SettingsService.defaultIntervalSeconds;
  int _distanceFilterMeters = SettingsService.defaultDistanceFilterMeters;
  bool _loaded = false;

  GpsAccuracySetting get accuracy => _accuracy;
  int get intervalSeconds => _intervalSeconds;
  int get distanceFilterMeters => _distanceFilterMeters;
  bool get loaded => _loaded;

  Future<void> load() async {
    _accuracy = await _settings.getAccuracy();
    _intervalSeconds = await _settings.getIntervalSeconds();
    _distanceFilterMeters = await _settings.getDistanceFilterMeters();
    _loaded = true;
    notifyListeners();
  }

  Future<void> setAccuracy(GpsAccuracySetting value) async {
    _accuracy = value;
    notifyListeners();
    await _settings.setAccuracy(value);
  }

  Future<void> setIntervalSeconds(int seconds) async {
    _intervalSeconds = seconds;
    notifyListeners();
    await _settings.setIntervalSeconds(seconds);
  }

  Future<void> setDistanceFilterMeters(int meters) async {
    _distanceFilterMeters = meters;
    notifyListeners();
    await _settings.setDistanceFilterMeters(meters);
  }

  /// TODO: brancher l'affichage de la taille du cache dans l'écran Réglages.
  Future<int?> cacheSizeBytes() => _tileCache.cacheSizeBytes();

  Future<void> clearTileCache() => _tileCache.clear();
}
