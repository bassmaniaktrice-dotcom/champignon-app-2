import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/map_config.dart';
import '../models/gps_accuracy.dart';
import '../providers/settings_provider.dart';
import '../theme/app_colors.dart';

/// Réglages de la précision GPS et informations sur le cache de tuiles.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Réglages')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          const _SectionTitle('Précision du GPS'),
          // API classique groupValue : compatible Flutter 3.41+
          // (RadioGroup existe aussi, mais groupValue reste clair et compilable).
          Column(
            children: [
              for (final value in GpsAccuracySetting.values)
                RadioListTile<GpsAccuracySetting>(
                  value: value,
                  groupValue: settings.accuracy,
                  onChanged: (selected) {
                    if (selected != null) settings.setAccuracy(selected);
                  },
                  title: Text(value.labelFr),
                  activeColor: AppColors.mossGreen,
                ),
            ],
          ),
          const _SectionTitle('Fréquence du tracé'),
          ListTile(
            title: const Text('Intervalle entre deux points'),
            subtitle: Text('${settings.intervalSeconds} secondes'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Slider(
              value: settings.intervalSeconds.toDouble(),
              min: 2,
              max: 15,
              divisions: 13,
              label: '${settings.intervalSeconds} s',
              onChanged: (v) => settings.setIntervalSeconds(v.round()),
            ),
          ),
          const _SectionTitle('Carte hors ligne'),
          const ListTile(
            title: Text('Cache des tuiles'),
            subtitle: Text(
              'Les zones déjà visitées avec Internet restent visibles hors réseau. '
              'Le téléchargement massif d’une région sur les tuiles publiques '
              'OpenStreetMap est interdit.',
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: OutlinedButton.icon(
              onPressed: () async {
                await settings.clearTileCache();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Cache de tuiles vidé.')),
                  );
                }
              },
              icon: const Icon(Icons.delete_outline),
              label: const Text('Vider le cache de la carte'),
            ),
          ),
          const _SectionTitle('À propos des cartes'),
          const ListTile(
            title: Text(MapConfig.osmAttribution),
            subtitle: Text(
              'Politique d’usage des tuiles : operations.osmfoundation.org',
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}
