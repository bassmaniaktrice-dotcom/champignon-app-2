import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/spot.dart';
import '../providers/spots_provider.dart';
import '../theme/app_colors.dart';

/// Photo d'un spot en plein écran (zoom avec deux doigts), avec la date,
/// les coordonnées et un bouton pour supprimer le spot.
class SpotDetailScreen extends StatelessWidget {
  const SpotDetailScreen({super.key, required this.spot});

  final Spot spot;

  Future<void> _confirmDelete(BuildContext context) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<SpotsProvider>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer ce spot ?'),
        content: const Text('La photo et la position seront effacées.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final ok = await provider.remove(spot);
    if (ok) {
      navigator.pop();
    } else {
      messenger.showSnackBar(
        const SnackBar(content: Text('Le spot n’a pas pu être supprimé.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final date = DateFormat.yMMMMEEEEd('fr_FR').add_Hm().format(spot.createdAt);
    final coords =
        '${spot.latitude.toStringAsFixed(6)}, ${spot.longitude.toStringAsFixed(6)}';
    final path = spot.photoPath;
    final hasPhoto = path != null && File(path).existsSync();

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text(
          'Spot',
          style: TextStyle(color: Colors.white),
        ),
        actions: [
          IconButton(
            tooltip: 'Supprimer',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // La photo prend toute la place ; InteractiveViewer = zoom / déplacement.
          Expanded(
            child: hasPhoto
                ? InteractiveViewer(
                    minScale: 1,
                    maxScale: 6,
                    child: Center(child: Image.file(File(path), fit: BoxFit.contain)),
                  )
                : const Center(
                    child: Text(
                      'Photo introuvable',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
          ),
          // Bandeau d'informations sous la photo.
          Container(
            width: double.infinity,
            color: AppColors.cream,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(date, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(coords),
                  if (spot.note != null && spot.note!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(spot.note!),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
