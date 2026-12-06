import 'package:flutter_map/flutter_map.dart';

import '../models/track_point.dart';
import '../theme/app_colors.dart';

/// Construit la ligne du parcours à partir des points GPS de la sortie.
class TrackPolyline {
  TrackPolyline._();

  static Polyline fromPoints(List<TrackPoint> points) {
    return Polyline(
      points: points.map((p) => p.latLng).toList(growable: false),
      color: AppColors.mossGreen,
      strokeWidth: 4,
    );
  }
}
