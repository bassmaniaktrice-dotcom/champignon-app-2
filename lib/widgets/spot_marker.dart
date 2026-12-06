import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../models/spot.dart';
import '../theme/app_colors.dart';

/// Marqueur d'un spot sur la carte (icône champignon / lieu).
class SpotMarker {
  SpotMarker._();

  static Marker fromSpot(Spot spot, {VoidCallback? onTap}) {
    return Marker(
      point: spot.latLng,
      width: 40,
      height: 40,
      alignment: Alignment.bottomCenter,
      child: GestureDetector(
        onTap: onTap,
        child: const Icon(
          Icons.location_on,
          color: AppColors.mossGreen,
          size: 36,
        ),
      ),
    );
  }
}
