import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/gps_accuracy.dart';

/// Localisation : permission, position courante, flux GPS continu.
///
/// Pour que le tracé continue écran éteint, le flux Android utilise un
/// service de premier plan (notification « Suivi de la sortie en cours »).
/// Sur Android 13+, la permission de notification est demandée pour
/// afficher cette notification.
class LocationService {
  LocationService();

  /// Vérifie / demande la permission de localisation précise.
  ///
  /// Retourne `false` si le GPS est éteint, si l'utilisateur refuse, ou
  /// s'il a choisi « ne plus demander » ([LocationPermission.deniedForever]).
  Future<bool> ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return false;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever ||
        permission == LocationPermission.unableToDetermine) {
      return false;
    }

    await _requestNotificationPermissionIfNeeded();

    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  }

  /// Message en français expliquant pourquoi [ensurePermission] a répondu
  /// « non » (GPS éteint, refus, refus définitif). À afficher à l'utilisateur.
  Future<String> permissionProblemMessage() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return 'Le GPS est éteint. Active-le dans les réglages du téléphone, puis réessaie.';
    }
    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.deniedForever) {
      return 'La localisation a été refusée définitivement. Autorise-la dans les réglages de l’appli Champignons.';
    }
    return 'La localisation a été refusée. Sans cette autorisation, impossible de te situer.';
  }

  /// Android 13+ : sans cette permission, la notification du suivi
  /// peut ne pas s'afficher. Un refus ne bloque pas le démarrage.
  Future<void> _requestNotificationPermissionIfNeeded() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    final status = await Permission.notification.status;
    if (status.isGranted || status.isLimited || status.isProvisional) {
      return;
    }
    await Permission.notification.request();
  }

  /// Position unique, pour créer un spot.
  Future<Position?> getCurrentPosition({
    GpsAccuracySetting accuracy = GpsAccuracySetting.high,
  }) async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: accuracy.toLocationAccuracy,
        ),
      );
    } on Exception {
      return null;
    }
  }

  /// Flux de positions. Sur Android, une mise à jour toutes les
  /// [intervalSeconds] secondes, avec notification de premier plan.
  Stream<Position> watchPosition({
    GpsAccuracySetting accuracy = GpsAccuracySetting.high,
    int intervalSeconds = 5,
    int distanceFilterMeters = 0,
  }) {
    final LocationSettings settings;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      settings = AndroidSettings(
        accuracy: accuracy.toLocationAccuracy,
        distanceFilter: distanceFilterMeters,
        intervalDuration: Duration(seconds: intervalSeconds),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'Champignons',
          notificationText: 'Suivi de la sortie en cours',
          enableWakeLock: true,
        ),
      );
    } else {
      settings = LocationSettings(
        accuracy: accuracy.toLocationAccuracy,
        distanceFilter: distanceFilterMeters,
      );
    }
    return Geolocator.getPositionStream(locationSettings: settings);
  }

  Future<void> openLocationSettings() => Geolocator.openLocationSettings();

  Future<void> openAppSettings() => Geolocator.openAppSettings();
}
