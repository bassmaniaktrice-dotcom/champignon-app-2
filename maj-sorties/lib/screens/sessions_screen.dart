import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/track_session.dart';
import '../providers/sessions_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/empty_state.dart';

/// Onglet « Sorties » : liste des parcours enregistrés.
///
/// Un appui sur une sortie l'affiche sur la carte (mode consultation) ;
/// [onShowOnMap] sert à basculer sur l'onglet Carte.
class SessionsScreen extends StatelessWidget {
  const SessionsScreen({super.key, required this.onShowOnMap});

  final VoidCallback onShowOnMap;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SessionsProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Mes sorties')),
      body: _body(context, provider),
    );
  }

  Widget _body(BuildContext context, SessionsProvider provider) {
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
    if (provider.sessions.isEmpty) {
      return const EmptyState(
        icon: Icons.route_outlined,
        title: 'Aucune sortie pour l’instant',
        message:
            'Sur la carte, démarre le suivi (triangle), puis arrête-le (carré) : ta sortie sera enregistrée ici.',
      );
    }
    return ListView.builder(
      itemCount: provider.sessions.length,
      itemBuilder: (context, index) {
        return _SessionTile(
          session: provider.sessions[index],
          onShowOnMap: onShowOnMap,
        );
      },
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.session, required this.onShowOnMap});

  final TrackSession session;
  final VoidCallback onShowOnMap;

  Future<void> _confirmDelete(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<SessionsProvider>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer cette sortie ?'),
        content: const Text('Le tracé et sa miniature seront effacés.'),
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

    final ok = await provider.delete(session);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ok ? 'Sortie supprimée.' : 'La sortie n’a pas pu être supprimée.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final date =
        DateFormat.yMMMMEEEEd('fr_FR').add_Hm().format(session.date.toLocal());
    final km = session.distanceKm.toStringAsFixed(2).replaceAll('.', ',');

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        leading: _thumbnail(),
        title: Text(date),
        subtitle: Text('$km km · ${session.pointCount} points'),
        trailing: IconButton(
          tooltip: 'Supprimer',
          icon: const Icon(Icons.delete_outline, color: AppColors.barkBrown),
          onPressed: () => _confirmDelete(context),
        ),
        onTap: () async {
          // On affiche cette sortie sur la carte, puis on ouvre l'onglet Carte.
          await context.read<SessionsProvider>().showSession(session);
          onShowOnMap();
        },
      ),
    );
  }

  Widget _thumbnail() {
    final path = session.thumbnailPath;
    if (path != null && File(path).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.file(
          File(path),
          width: 84,
          height: 56,
          cacheWidth: 252, // miniature légère
          fit: BoxFit.cover,
        ),
      );
    }
    return const CircleAvatar(
      backgroundColor: AppColors.mossGreen,
      child: Icon(Icons.route, color: Colors.white),
    );
  }
}
