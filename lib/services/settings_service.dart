import 'package:shared_preferences/shared_preferences.dart';

import '../models/gps_accuracy.dart';

/// Réglages persistés (précision GPS, intervalle du tracé).
class SettingsService {
  SettingsService();

  static const _accuracyKey = 'gps_accuracy';
  static const _intervalKey = 'gps_interval_seconds';
  static const _distanceKey = 'gps_distance_filter_m';

  static const int defaultIntervalSeconds = 5;
  static const int defaultDistanceFilterMeters = 0;

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _store async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<GpsAccuracySetting> getAccuracy() async {
    final raw = (await _store).getString(_accuracyKey);
    return GpsAccuracySettingX.fromStorage(raw);
  }

  Future<void> setAccuracy(GpsAccuracySetting value) async {
    await (await _store).setString(_accuracyKey, value.name);
  }

  Future<int> getIntervalSeconds() async {
    return (await _store).getInt(_intervalKey) ?? defaultIntervalSeconds;
  }

  Future<void> setIntervalSeconds(int seconds) async {
    await (await _store).setInt(_intervalKey, seconds);
  }

  Future<int> getDistanceFilterMeters() async {
    return (await _store).getInt(_distanceKey) ?? defaultDistanceFilterMeters;
  }

  Future<void> setDistanceFilterMeters(int meters) async {
    await (await _store).setInt(_distanceKey, meters);
  }
}
