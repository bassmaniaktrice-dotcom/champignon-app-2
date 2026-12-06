/// Une sortie terminée : un résumé du parcours GPS enregistré à l'arrêt du suivi.
///
/// Les points détaillés restent dans la table `track_points` (liés par
/// [outingId]) ; la table `sessions` ne garde que le résumé et la miniature.
class TrackSession {
  const TrackSession({
    this.id,
    required this.outingId,
    required this.date,
    required this.distanceKm,
    required this.pointCount,
    this.thumbnailPath,
  });

  final int? id;

  /// Identifiant de la sortie (même valeur que dans `track_points`).
  final String outingId;

  /// Date de début de la sortie (premier point GPS).
  final DateTime date;

  /// Distance totale parcourue, en kilomètres.
  final double distanceKm;

  final int pointCount;

  /// Chemin de la miniature PNG du tracé (peut être absent).
  final String? thumbnailPath;

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'outing_id': outingId,
      'date': date.toIso8601String(),
      'distance_km': distanceKm,
      'point_count': pointCount,
      'thumbnail_path': thumbnailPath,
    };
  }

  factory TrackSession.fromMap(Map<String, Object?> map) {
    return TrackSession(
      id: map['id'] as int?,
      outingId: map['outing_id']! as String,
      date: DateTime.parse(map['date']! as String),
      distanceKm: (map['distance_km'] as num).toDouble(),
      pointCount: (map['point_count'] as num).toInt(),
      thumbnailPath: map['thumbnail_path'] as String?,
    );
  }

  TrackSession copyWith({int? id}) {
    return TrackSession(
      id: id ?? this.id,
      outingId: outingId,
      date: date,
      distanceKm: distanceKm,
      pointCount: pointCount,
      thumbnailPath: thumbnailPath,
    );
  }
}
