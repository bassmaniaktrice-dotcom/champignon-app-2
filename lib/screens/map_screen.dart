import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cache/flutter_map_cache.dart';
import 'package:provider/provider.dart';

import '../config/map_config.dart';
import '../providers/spots_provider.dart';
import '../providers/tracking_provider.dart';
import '../services/tile_cache_service.dart';
import '../theme/app_colors.dart';
import '../widgets/osm_attribution.dart';
import '../widgets/spot_marker.dart';
import '../widgets/track_polyline.dart';

/// Écran principal : carte OSM, spots et tracé de la sortie en cours.
class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tileCache = context.read<TileCacheService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Carte')),
      body: FutureBuilder<CacheStore>(
        future: tileCache.getStore(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Erreur du cache de carte : ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return _MapView(cacheStore: snapshot.data!);
        },
      ),
    );
  }
}

class _MapView extends StatelessWidget {
  const _MapView({required this.cacheStore});

  final CacheStore cacheStore;

  @override
  Widget build(BuildContext context) {
    final spots = context.watch<SpotsProvider>().spots;
    final tracking = context.watch<TrackingProvider>();

    return Stack(
      children: [
        FlutterMap(
          options: const MapOptions(
            initialCenter: MapConfig.defaultCenter,
            initialZoom: MapConfig.defaultZoom,
          ),
          children: [
            TileLayer(
              urlTemplate: MapConfig.urlTemplate,
              userAgentPackageName: MapConfig.userAgentPackageName,
              tileProvider: CachedTileProvider(
                store: cacheStore,
                maxStale: MapConfig.tileCacheMaxStale,
              ),
            ),
            if (tracking.points.length >= 2)
              PolylineLayer(
                polylines: [TrackPolyline.fromPoints(tracking.points)],
              ),
            MarkerLayer(
              markers: [
                for (final spot in spots) SpotMarker.fromSpot(spot),
              ],
            ),
          ],
        ),
        const OsmAttribution(),
        Positioned(
          right: 16,
          bottom: 24,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FloatingActionButton.small(
                heroTag: 'toggle-track',
                backgroundColor: tracking.isRunning
                    ? const Color(0xFF8B3A2A)
                    : AppColors.mossGreen,
                onPressed: () async {
                  if (tracking.isRunning) {
                    await tracking.stop();
                  } else {
                    await tracking.start();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            tracking.error ?? 'Démarrage du suivi…',
                          ),
                        ),
                      );
                    }
                  }
                },
                child: Icon(
                  tracking.isRunning ? Icons.stop : Icons.play_arrow,
                ),
              ),
              const SizedBox(height: 12),
              FloatingActionButton(
                heroTag: 'add-spot',
                onPressed: () async {
                  final created =
                      await context.read<SpotsProvider>().createSpotFromPhoto();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        created
                            ? 'Spot enregistré.'
                            : 'La création de spot n’est pas encore branchée (squelette).',
                      ),
                    ),
                  );
                },
                child: const Icon(Icons.camera_alt),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
