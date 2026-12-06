import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/spot.dart';
import '../providers/spots_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/empty_state.dart';
import 'spot_detail_screen.dart';

/// Liste des spots enregistrés, avec aperçu photo.
class SpotsListScreen extends StatelessWidget {
  const SpotsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SpotsProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Mes spots')),
      body: _body(context, provider),
    );
  }

  Widget _body(BuildContext context, SpotsProvider provider) {
    if (provider.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null) {
      return EmptyState(
        icon: Icons.error_outline,
        title: 'Erreur',
        message: provider.error!,
      );
    }
    if (provider.spots.isEmpty) {
      return const EmptyState(
        icon: Icons.park_outlined,
        title: 'Aucun spot pour l’instant',
        message:
            'Sur la carte, appuie sur le bouton appareil photo : ta trouvaille apparaîtra ici avec sa miniature.',
      );
    }
    return ListView.builder(
      itemCount: provider.spots.length,
      itemBuilder: (context, index) {
        return _SpotTile(spot: provider.spots[index]);
      },
    );
  }
}

class _SpotTile extends StatelessWidget {
  const _SpotTile({required this.spot});

  final Spot spot;

  @override
  Widget build(BuildContext context) {
    final date = DateFormat.yMMMd('fr_FR').add_Hm().format(spot.createdAt);
    final coords =
        '${spot.latitude.toStringAsFixed(5)}, ${spot.longitude.toStringAsFixed(5)}';
    return Card(
      child: ListTile(
        leading: _thumb(),
        title: Text(spot.note?.isNotEmpty == true ? spot.note! : 'Spot'),
        subtitle: Text('$date\n$coords'),
        isThreeLine: true,
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => SpotDetailScreen(spot: spot),
            ),
          );
        },
      ),
    );
  }

  Widget _thumb() {
    final path = spot.photoPath;
    if (path != null && File(path).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.file(
          File(path),
          width: 56,
          height: 56,
          cacheWidth: 168, // miniature légère : on ne charge pas la photo entière
          fit: BoxFit.cover,
        ),
      );
    }
    return const CircleAvatar(
      backgroundColor: AppColors.mossGreen,
      child: Icon(Icons.photo, color: Colors.white),
    );
  }
}
