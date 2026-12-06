import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/spot.dart';
import '../theme/app_colors.dart';

/// Consultation d'un spot : photo en grand, coordonnées et date.
class SpotDetailScreen extends StatelessWidget {
  const SpotDetailScreen({super.key, required this.spot});

  final Spot spot;

  @override
  Widget build(BuildContext context) {
    final date = DateFormat.yMMMMEEEEd('fr_FR').add_Hm().format(spot.createdAt);
    final path = spot.photoPath;
    final hasPhoto = path != null && File(path).existsSync();

    return Scaffold(
      appBar: AppBar(title: const Text('Détail du spot')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AspectRatio(
            aspectRatio: 4 / 3,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(16),
              ),
              child: hasPhoto
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.file(File(path), fit: BoxFit.cover),
                    )
                  : const Center(
                      child: Icon(
                        Icons.photo_outlined,
                        size: 64,
                        color: AppColors.mossGreen,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Date', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(date),
          const SizedBox(height: 16),
          Text('Coordonnées', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            '${spot.latitude.toStringAsFixed(6)}, ${spot.longitude.toStringAsFixed(6)}',
          ),
          if (spot.note != null && spot.note!.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('Note', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(spot.note!),
          ],
        ],
      ),
    );
  }
}
