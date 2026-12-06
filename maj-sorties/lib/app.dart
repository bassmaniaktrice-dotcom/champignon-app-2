import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/sessions_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/spots_provider.dart';
import 'providers/tracking_provider.dart';
import 'screens/home_shell.dart';
import 'services/database_service.dart';
import 'services/location_service.dart';
import 'services/photo_service.dart';
import 'services/settings_service.dart';
import 'services/tile_cache_service.dart';
import 'services/track_thumbnail_service.dart';
import 'theme/app_theme.dart';

/// Racine de l'application : thème, services et navigation.
class ChampignonsApp extends StatelessWidget {
  const ChampignonsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider(
          create: (_) => DatabaseService(),
          dispose: (_, db) => db.close(),
        ),
        Provider(create: (_) => LocationService()),
        Provider(create: (_) => PhotoService()),
        Provider(create: (_) => SettingsService()),
        Provider(create: (_) => TileCacheService()),
        Provider(create: (_) => TrackThumbnailService()),
        ChangeNotifierProvider(
          create: (context) => SpotsProvider(
            database: context.read<DatabaseService>(),
            location: context.read<LocationService>(),
            photos: context.read<PhotoService>(),
          )..load(),
        ),
        ChangeNotifierProvider(
          create: (context) => TrackingProvider(
            location: context.read<LocationService>(),
            database: context.read<DatabaseService>(),
            settings: context.read<SettingsService>(),
          ),
        ),
        // Sorties terminées (table `sessions`) et affichage des tracés.
        ChangeNotifierProvider(
          create: (context) => SessionsProvider(
            database: context.read<DatabaseService>(),
            thumbnails: context.read<TrackThumbnailService>(),
          )..load(),
        ),
        ChangeNotifierProvider(
          create: (context) => SettingsProvider(
            settings: context.read<SettingsService>(),
            tileCache: context.read<TileCacheService>(),
          )..load(),
        ),
      ],
      child: MaterialApp(
        title: 'Champignons',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const HomeShell(),
      ),
    );
  }
}
