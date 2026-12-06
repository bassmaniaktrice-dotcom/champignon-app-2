import 'package:geolocator/geolocator.dart';

/// Niveau de précision GPS choisi dans les réglages.
enum GpsAccuracySetting {
  low,
  medium,
  high,
  best,
}

extension GpsAccuracySettingX on GpsAccuracySetting {
  String get labelFr {
    switch (this) {
      case GpsAccuracySetting.low:
        return 'Économie de batterie';
      case GpsAccuracySetting.medium:
        return 'Équilibré';
      case GpsAccuracySetting.high:
        return 'Précis';
      case GpsAccuracySetting.best:
        return 'Le plus précis';
    }
  }

  LocationAccuracy get toLocationAccuracy {
    switch (this) {
      case GpsAccuracySetting.low:
        return LocationAccuracy.low;
      case GpsAccuracySetting.medium:
        return LocationAccuracy.medium;
      case GpsAccuracySetting.high:
        return LocationAccuracy.high;
      case GpsAccuracySetting.best:
        return LocationAccuracy.best;
    }
  }

  static GpsAccuracySetting fromStorage(String? value) {
    return GpsAccuracySetting.values.firstWhere(
      (item) => item.name == value,
      orElse: () => GpsAccuracySetting.high,
    );
  }
}
