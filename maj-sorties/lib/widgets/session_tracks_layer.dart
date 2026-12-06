import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../providers/sessions_provider.dart';
import '../theme/app_colors.dart';

/// Dessine sur la carte les tracés des sorties passées.
///
/// En consultation, il n'y a qu'un tracé (brun écorce, épais). En historique,
/// chaque sortie reçoit une nuance de vert mousse ou de brun écorce, toujours
/// la même pour une sortie donnée (choisie avec son identifiant).
class SessionTracksLayer extends StatelessWidget {
  const SessionTracksLayer({
    super.key,
    required this.tracks,
    required this.mode,
  });

  final List<DisplayedTrack> tracks;
  final TrackDisplayMode mode;

  /// Nuances alternées de brun et de vert, proches de la palette de l'appli.
  static const List<Color> palette = [
    AppColors.barkBrown,
    AppColors.mossGreenDark,
    Color(0xFFA0693F), // brun clair
    Color(0xFF7FA98B), // vert mousse clair
    AppColors.barkBrownDark,
    Color(0xFFC49A6C), // brun sable
  ];

  static Color colorFor(int? sessionId) {
    return palette[(sessionId ?? 0) % palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final consult = mode == TrackDisplayMode.consult;
    return PolylineLayer(
      polylines: [
        for (final track in tracks)
          Polyline(
            points: track.points,
            color: consult
                ? AppColors.barkBrown
                : colorFor(track.session.id).withValues(alpha: 0.9),
            strokeWidth: consult ? 5 : 4,
          ),
      ],
    );
  }
}
