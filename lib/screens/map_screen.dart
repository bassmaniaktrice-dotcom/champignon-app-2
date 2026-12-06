import 'dart:math' as math;

import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cache/flutter_map_cache.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../config/map_config.dart';
import '../models/spot.dart';
import '../providers/spots_provider.dart';
import '../providers/tracking_provider.dart';
import '../services/location_service.dart';
import '../services/tile_cache_service.dart';
import '../theme/app_colors.dart';
import '../widgets/osm_attribution.dart';
import '../widgets/spot_marker.dart';
import '../widgets/track_polyline.dart';
import 'spot_detail_screen.dart';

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
            return Center(
              child: Text('Erreur du cache de carte : ${snapshot.error}'),
            );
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

class _MapView extends StatefulWidget {
  const _MapView({required this.cacheStore});

  final CacheStore cacheStore;

  @override
  State<_MapView> createState() => _MapViewState();
}

class _MapViewState extends State<_MapView> {
  /// Permet de déplacer la carte par le code (recentrer, aller sur un spot).
  final MapController _mapController = MapController();

  /// Zoom utilisé quand on se recentre sur sa position.
  static const double _locateZoom = 17;

  /// Évite de lancer deux recherches de position en même temps.
  bool _locating = false;

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Bouton « photo » : crée un spot (photo + GPS + date).
  Future<void> _addSpot() async {
    final result = await context.read<SpotsProvider>().createSpotFromPhoto();
    if (!mounted) return;
    _showMessage(result.message);

    // Si le spot est créé, on centre la carte dessus pour le voir tout de suite.
    final spot = result.spot;
    if (spot != null) {
      _mapController.move(
        spot.latLng,
        math.max(_mapController.camera.zoom, 16),
      );
    }
  }

  /// Bouton « ma position » : recentre la carte sur le GPS.
  Future<void> _recenter() async {
    if (_locating) return;
    setState(() => _locating = true);
    final location = context.read<LocationService>();
    try {
      // Étape 1 : GPS allumé et permission accordée ?
      final allowed = await location.ensurePermission();
      if (!allowed) {
        _showMessage(await location.permissionProblemMessage());
        return;
      }

      // Étape 2 : même source de position que le suivi (LocationService).
      final position = await location
          .getCurrentPosition()
          .timeout(const Duration(seconds: 20), onTimeout: () => null);
      if (position == null) {
        _showMessage('Position GPS introuvable. Va à l’extérieur et réessaie.');
        return;
      }

      // Étape 3 : on déplace la carte avec un zoom d'environ 17.
      if (!mounted) return;
      _mapController.move(
        LatLng(position.latitude, position.longitude),
        _locateZoom,
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  /// Appui sur un marqueur : photo en plein écran, date et coordonnées.
  void _openSpot(Spot spot) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => SpotDetailScreen(spot: spot)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spotsProvider = context.watch<SpotsProvider>();
    final spots = spotsProvider.spots;
    final tracking = context.watch<TrackingProvider>();

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: const MapOptions(
            initialCenter: MapConfig.defaultCenter,
            initialZoom: MapConfig.defaultZoom,
          ),
          children: [
            TileLayer(
              urlTemplate: MapConfig.urlTemplate,
              userAgentPackageName: MapConfig.userAgentPackageName,
              tileProvider: CachedTileProvider(
                store: widget.cacheStore,
                maxStale: MapConfig.tileCacheMaxStale,
              ),
            ),
            if (tracking.points.length >= 2)
              PolylineLayer(
                polylines: [TrackPolyline.fromPoints(tracking.points)],
              ),
            // Un marqueur par spot ; un appui ouvre la photo en grand.
            MarkerLayer(
              markers: [
                for (final spot in spots)
                  SpotMarker.fromSpot(spot, onTap: () => _openSpot(spot)),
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
              // Recentrer sur ma position.
              FloatingActionButton.small(
                heroTag: 'my-location',
                tooltip: 'Ma position',
                onPressed: _locating ? null : _recenter,
                child: _locating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.my_location),
              ),
              const SizedBox(height: 12),
              // Démarrer / arrêter le suivi du parcours.
              FloatingActionButton.small(
                heroTag: 'toggle-track',
                tooltip: tracking.isRunning ? 'Arrêter le suivi' : 'Démarrer le suivi',
                backgroundColor: tracking.isRunning
                    ? const Color(0xFF8B3A2A)
                    : AppColors.mossGreen,
                onPressed: () async {
                  if (tracking.isRunning) {
                    await tracking.stop();
                  } else {
                    await tracking.start();
                    _showMessage(tracking.error ?? 'Démarrage du suivi…');
                  }
                },
                child: Icon(
                  tracking.isRunning ? Icons.stop : Icons.play_arrow,
                ),
              ),
              const SizedBox(height: 12),
              // Photo : crée un spot.
              FloatingActionButton(
                heroTag: 'add-spot',
                tooltip: 'Photographier un spot',
                onPressed: spotsProvider.creating ? null : _addSpot,
                child: spotsProvider.creating
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.camera_alt),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
