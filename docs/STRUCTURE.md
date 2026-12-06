# Structure du projet Champignons

Squelette Flutter Android (version 1.0 prévue). Ce document décrit
l’arborescence, le rôle de chaque fichier, l’architecture des écrans et
le modèle de données SQLite.

## Arborescence

```
champignons-app/
├── pubspec.yaml                 # Nom, version, dépendances
├── analysis_options.yaml        # Règles de qualité du code
├── .gitignore
├── README.md                    # Guide d’installation pour non-développeur
├── .github/workflows/build-apk.yml   # Compilation automatique de l’APK
├── docs/
│   ├── STRUCTURE.md             # Ce fichier
│   └── build-apk.yml.copie      # Copie visible du workflow (si .github a été oublié)
├── tool/
│   └── prepare_android.py       # Injecte permissions et signature après `flutter create`
├── test/
│   └── spot_model_test.dart
└── lib/
    ├── main.dart                # Point d’entrée
    ├── app.dart                 # Thème, services, navigation
    ├── config/map_config.dart   # Tuiles OSM, attribution, centre Niort
    ├── theme/
    │   ├── app_colors.dart      # Codes hexadécimaux de la palette
    │   └── app_theme.dart       # Thème Material 3
    ├── models/
    │   ├── spot.dart            # Spot (GPS + photo + date)
    │   ├── track_point.dart     # Point d’un tracé de sortie
    │   └── gps_accuracy.dart    # Niveaux de précision
    ├── services/
    │   ├── database_service.dart    # SQLite (schéma + signatures CRUD)
    │   ├── location_service.dart    # GPS (signatures + TODO)
    │   ├── photo_service.dart       # Appareil photo (signatures + TODO)
    │   ├── tile_cache_service.dart  # Cache des tuiles déjà vues
    │   └── settings_service.dart    # Réglages persistés
    ├── providers/
    │   ├── spots_provider.dart
    │   ├── tracking_provider.dart
    │   └── settings_provider.dart
    ├── screens/
    │   ├── home_shell.dart          # Barre du bas, 3 onglets
    │   ├── map_screen.dart          # Carte + spots + tracé
    │   ├── spots_list_screen.dart   # Liste avec aperçus photo
    │   ├── spot_detail_screen.dart  # Photo en grand
    │   └── settings_screen.dart     # Précision GPS
    └── widgets/
        ├── empty_state.dart
        ├── osm_attribution.dart
        ├── spot_marker.dart
        └── track_polyline.dart
```

Le dossier `android/` n’est **pas** commité. GitHub Actions le génère
avec `flutter create --platforms=android`, puis exécute
`tool/prepare_android.py`. Voir la section « Compilation » plus bas.

## Palette (hexadécimal)

Définie dans `lib/theme/app_colors.dart` :

| Rôle                    | Nom           | Code      |
|-------------------------|---------------|-----------|
| Boutons / icônes actives| vert mousse   | `#4A7C59` |
| Vert mousse foncé       | mossGreenDark | `#3A6247` |
| Titres                  | brun écorce   | `#6B3E26` |
| Brun écorce foncé       | barkBrownDark | `#4A2C1A` |
| Fond d’écran            | blanc cassé   | `#F6F1E8` |
| Fond des cartes         | crème         | `#F3E6C4` |
| Texte courant           | encre         | `#2C241C` |

## Architecture des écrans

```mermaid
flowchart TB
  main[main.dart] --> app[ChampignonsApp]
  app --> providers[Providers: spots, tracé, réglages]
  providers --> shell[HomeShell - 3 onglets]
  shell --> map[MapScreen<br/>carte OSM + spots + tracé]
  shell --> list[SpotsListScreen]
  shell --> settings[SettingsScreen]
  list --> detail[SpotDetailScreen]
  map -->|FAB appareil photo| spotsSvc[SpotsProvider.createSpotFromPhoto]
  map -->|FAB lecture / stop| trackSvc[TrackingProvider.start / stop]
  spotsSvc --> db[DatabaseService SQLite]
  spotsSvc --> loc[LocationService]
  spotsSvc --> photo[PhotoService]
  trackSvc --> loc
  trackSvc --> db
  map --> tiles[TileCacheService + flutter_map_cache]
  settings --> pref[SettingsService shared_preferences]
```

- **Carte** : `FlutterMap` centré sur Niort, tuiles OSM avec cache fichier,
  attribution obligatoire, marqueurs des spots, polyligne du tracé en cours,
  deux boutons (photo / suivi). Le branchement GPS + photo est en TODO.
- **Spots** : liste des enregistrements, aperçu photo, ouverture du détail.
- **Réglages** : précision GPS, intervalle du tracé, vidage du cache,
  rappel de la licence / politique des tuiles.

L’état est exposé avec le paquet `provider` (plus simple que Riverpod pour
un premier projet).

## Modèle de données SQLite

Fichier : `champignons.db` dans le dossier documents de l’appli.
Créé par `DatabaseService` (version de schéma 1).

```sql
CREATE TABLE spots (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  latitude REAL NOT NULL,
  longitude REAL NOT NULL,
  photo_path TEXT,          -- chemin local de la photo
  created_at TEXT NOT NULL, -- ISO-8601
  note TEXT
);

CREATE TABLE track_points (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  outing_id TEXT NOT NULL,  -- identifiant de la sortie
  latitude REAL NOT NULL,
  longitude REAL NOT NULL,
  recorded_at TEXT NOT NULL,
  accuracy_m REAL
);

CREATE INDEX idx_track_points_outing ON track_points(outing_id);
```

Hors périmètre v1.0 : synchronisation entre téléphones, partage de
position en temps réel, compte utilisateur.

## Compilation Android (approche retenue)

Le dossier `android/` dépend de la version de Flutter (Gradle, Kotlin,
plugin Android). Le commiter figé risquerait d’être incompatible avec
le Flutter de GitHub Actions.

Approche retenue, plus robuste :

1. L’action installe Flutter **stable** et Java 17.
2. Si `android/app/src/main/AndroidManifest.xml` est absent, elle lance
   `flutter create --platforms=android --org fr.patriceleon --project-name champignons_app .`
3. `tool/prepare_android.py` (idempotent) :
   - injecte les permissions (localisation précise et arrière-plan,
     caméra, Internet, service de premier plan / localisation,
     notifications, réveil) ;
   - renomme l’appli en « Champignons » ;
   - force un `minSdk` d’au moins 24 ;
   - signe l’APK *release* avec la **clé debug** (installation
     personnelle, pas le Play Store).
4. `flutter build apk --release` puis publication de l’artefact
   `champignons-apk`.

## Dépendances et licences

Versions vérifiées sur [pub.dev](https://pub.dev) le 4 décembre 2026.

| Paquet                    | Contrainte dans pubspec | Dernière vue | Licence      |
|---------------------------|-------------------------|--------------|--------------|
| flutter_map               | ^8.4.0                  | 8.4.0        | BSD-3-Clause |
| latlong2                  | ^0.10.1                 | 0.10.1       | Apache-2.0   |
| flutter_map_cache         | ^2.1.2                  | 2.1.2        | MIT          |
| http_cache_file_store     | ^3.1.0                  | 3.1.0        | Apache-2.0   |
| dio                       | ^5.11.1                 | 5.11.1       | MIT          |
| dio_cache_interceptor     | ^4.1.0                  | 4.1.0        | Apache-2.0   |
| geolocator                | ^14.1.2                 | 14.1.2       | MIT          |
| image_picker              | ^1.2.4                  | 1.2.4        | BSD-3-Clause |
| sqflite                   | >=2.4.2+1 <2.4.3        | 2.4.2+1 (*)  | BSD-2-Clause |
| path_provider             | ^2.1.6                  | 2.1.6        | BSD-3-Clause |
| path                      | ^1.9.1                  | 1.9.1        | BSD-3-Clause |
| permission_handler        | ^13.0.2                 | 13.0.2       | MIT          |
| provider                  | ^6.1.5+1                | 6.1.5+1      | MIT          |
| shared_preferences        | ^2.5.6                  | 2.5.6        | BSD-3-Clause |
| intl                      | ^0.20.3                 | 0.20.3       | BSD-3-Clause |
| cupertino_icons           | ^1.0.8                  | 1.0.9 (**)   | MIT          |

(*) `sqflite` 2.4.3 et suivants exigent Flutter 3.44 / Dart 3.12. On
reste sur 2.4.2+1 pour rester compatible avec Flutter 3.41 (minimum de
`flutter_map` 8.4, `image_picker` 1.2.4 et `shared_preferences` 2.5.6).

(**) `cupertino_icons` 2.0.0 exige Dart 3.12 ; la contrainte `^1.0.8`
prend 1.0.9, pas 2.0.0.

### Paquet de cache non retenu : `flutter_map_tile_caching`

`flutter_map_tile_caching` (10.1.1, plus récemment 11.0.0-dev.x) est sous
**GPL-3.0**. L’intégrer dans l’appli obligerait, en cas de distribution,
à publier aussi le code source de l’appli sous GPL-3.0, sauf à acheter
une licence propriétaire auprès de l’auteur. Pour un usage personnel
avec cache « au fil de la navigation », `flutter_map_cache` (MIT)
suffit et n’entraîne pas cette contrainte.

## Points d’attention

### Politique des tuiles OpenStreetMap

- Attribution obligatoire : « © OpenStreetMap contributors ».
- Identifiant d’application obligatoire (`userAgentPackageName`).
- **Téléchargement massif interdit** sur `tile.openstreetmap.org`.
  Cette appli ne pré-télécharge pas une région : elle cache seulement
  les tuiles déjà affichées à l’écran.
- Détail : <https://operations.osmfoundation.org/policies/tiles/>

### Suivi GPS en arrière-plan

Sans service de premier plan (notification visible « Suivi en cours »),
Android coupe souvent le GPS une fois l’écran éteint ou l’appli
minimisée. Les permissions sont déjà prévues dans le manifeste. Le
branchement (`AndroidSettings` + `ForegroundNotificationConfig` de
geolocator) est en TODO dans `LocationService`. Sur Android 10+, la
permission « autoriser en arrière-plan » se demande **après** « pendant
l’utilisation ». Sur Android 13+, il faut aussi les notifications.

### APK signé avec la clé debug

Pratique pour installer l’appli sur son propre téléphone. Inadapté au
Play Store. Play Protect peut afficher un avertissement : c’est
attendu pour une appli hors magasin.
