import 'package:latlong2/latlong.dart';

/// Un «spot » de ramasse : un point GPS, une photo optionnelle et une date.
class Spot {
  const Spot({
    this.id,
    required this.latitude,
    required this.longitude,
    this.photoPath,
    required this.createdAt,
    this.note,
  });

  final int? id;
  final double latitude;
  final double longitude;

  /// Chemin local du fichier photo (stockage interne de l'appli).
  final String? photoPath;

  final DateTime createdAt;
  final String? note;

  LatLng get latLng => LatLng(latitude, longitude);

  Spot copyWith({
    int? id,
    double? latitude,
    double? longitude,
    String? photoPath,
    DateTime? createdAt,
    String? note,
  }) {
    return Spot(
      id: id ?? this.id,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      photoPath: photoPath ?? this.photoPath,
      createdAt: createdAt ?? this.createdAt,
      note: note ?? this.note,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'latitude': latitude,
      'longitude': longitude,
      'photo_path': photoPath,
      'created_at': createdAt.toIso8601String(),
      'note': note,
    };
  }

  factory Spot.fromMap(Map<String, Object?> map) {
    return Spot(
      id: map['id'] as int?,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      photoPath: map['photo_path'] as String?,
      createdAt: DateTime.parse(map['created_at']! as String),
      note: map['note'] as String?,
    );
  }
}
