import 'package:latlong2/latlong.dart';

/// Un point du tracé GPS d'une sortie (enregistré toutes les quelques secondes).
class TrackPoint {
  const TrackPoint({
    this.id,
    required this.outingId,
    required this.latitude,
    required this.longitude,
    required this.recordedAt,
    this.accuracyMeters,
  });

  final int? id;

  /// Identifiant de la sortie à laquelle appartient ce point.
  final String outingId;

  final double latitude;
  final double longitude;
  final DateTime recordedAt;

  /// Précision horizontale rapportée par le GPS, en mètres (si disponible).
  final double? accuracyMeters;

  LatLng get latLng => LatLng(latitude, longitude);

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'outing_id': outingId,
      'latitude': latitude,
      'longitude': longitude,
      'recorded_at': recordedAt.toIso8601String(),
      'accuracy_m': accuracyMeters,
    };
  }

  factory TrackPoint.fromMap(Map<String, Object?> map) {
    return TrackPoint(
      id: map['id'] as int?,
      outingId: map['outing_id']! as String,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      recordedAt: DateTime.parse(map['recorded_at']! as String),
      accuracyMeters: (map['accuracy_m'] as num?)?.toDouble(),
    );
  }
}
