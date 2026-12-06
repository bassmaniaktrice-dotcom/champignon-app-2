import 'package:flutter/material.dart';

import '../providers/sessions_provider.dart';
import '../theme/app_colors.dart';

/// Sélecteur à trois choix posé sur la carte : rien / consultation / historique.
class TrackModeSelector extends StatelessWidget {
  const TrackModeSelector({
    super.key,
    required this.mode,
    required this.onChanged,
  });

  final TrackDisplayMode mode;
  final ValueChanged<TrackDisplayMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<TrackDisplayMode>(
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        backgroundColor: AppColors.cream,
        foregroundColor: AppColors.barkBrown,
        selectedBackgroundColor: AppColors.mossGreen,
        selectedForegroundColor: Colors.white,
        side: const BorderSide(color: AppColors.barkBrown, width: 0.8),
        visualDensity: VisualDensity.compact,
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
      segments: const [
        ButtonSegment(value: TrackDisplayMode.none, label: Text('Rien')),
        ButtonSegment(
          value: TrackDisplayMode.consult,
          label: Text('Consultation'),
        ),
        ButtonSegment(
          value: TrackDisplayMode.history,
          label: Text('Historique'),
        ),
      ],
      selected: {mode},
      onSelectionChanged: (selection) => onChanged(selection.first),
    );
  }
}
