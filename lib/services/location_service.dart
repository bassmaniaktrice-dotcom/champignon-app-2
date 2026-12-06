import 'package:geolocator/geolocator.dart';

import '../models/gps_accuracy.dart';

/// Localisation : permission, position courante, flux GPS continu.
///
/// Points d'attention (à traiter dans l'implémentation complète) :
/// - Sur Android 10+, ACCESS_BACKGROUND_LOCATION est une permission
///   séparée, à demander *après* la localisation « pendant l'utilisation ».
/// - Pour que le tracé continue écran éteint, il faut un service de
///   premier plan (notification permanente) : AndroidSettings +
///   ForegroundNotificationConfig de geolocator, déjà prévus dans le
///   manifeste. Sans cela, Android coupe le GPS en arrière-plan.
/// - Android 13+ : permission POST_NOTIFICATIONS pour afficher cette
///   notification.
class LocationService {
  LocationService();

  /// Vérifie / demande la permission de localisation précise.
  Future<bool> ensurePermission() async {
    // TODO: Geolocator.checkPermission / requestPermission,
    // et gérer deniedForever en ouvrant les réglages de l'appli.
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return false;
    return false;
  }

  /// Position unique, pour créer un spot.
  Future<Position?> getCurrentPosition({
    GpsAccuracySetting accuracy = GpsAccuracySetting.high,
  }) async {
    // TODO: appeler Geolocator.getCurrentPosition avec LocationSettings.
    return null;
  }

  /// Flux de positions (une mise à jour toutes les [intervalSeconds] secondes
  /// côté Android, via AndroidSettings.intervalDuration).
  Stream<Position> watchPosition({
    GpsAccuracySetting accuracy = GpsAccuracySetting.high,
    int intervalSeconds = 5,
    int distanceFilterMeters = 0,
  }) {
    // TODO: Geolocator.getPositionStream avec, sur Android :
    // AndroidSettings(
    //   accuracy: accuracy.toLocationAccuracy,
    //   distanceFilter: distanceFilterMeters,
    //   intervalDuration: Duration(seconds: intervalSeconds),
    //   foregroundNotificationConfig: ForegroundNotificationConfig(
    //     notificationTitle: 'Champignons',
    //     notificationText: 'Suivi de la sortie en cours',
    //     enableWakeLock: true,
    //   ),
    // );
    return const Stream<Position>.empty();
  }

  Future<void> openLocationSettings() => Geolocator.openLocationSettings();

  Future<void> openAppSettings() => Geolocator.openAppSettings();
}
