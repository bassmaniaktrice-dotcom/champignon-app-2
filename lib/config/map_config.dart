import 'package:latlong2/latlong.dart';

/// Configuration de la carte et des tuiles OpenStreetMap.
///
/// Politique d'usage des tuiles OSM (à respecter) :
/// https://operations.osmfoundation.org/policies/tiles/
///
/// Points importants :
/// - L'attribution « © OpenStreetMap contributors » est obligatoire.
/// - Un User-Agent (ou `userAgentPackageName`) identifiant l'appli est
///   obligatoire ; les requêtes anonymes sont bloquées.
/// - Le téléchargement massif / en masse (bulk) est **interdit** sur
///   `tile.openstreetmap.org`. On ne pré-télécharge pas une région entière
///   depuis ce serveur. Le cache de cette appli ne retient que les tuiles
///   déjà vues pendant la navigation.
/// - Pour un usage plus intensif, utiliser un autre fournisseur (tuiles
///   OSM France, un serveur personnel, MapTiler, etc.) dans le respect
///   de *leur* politique.
class MapConfig {
  MapConfig._();

  /// Serveur public OSM — usage léger uniquement, voir ci-dessus.
  static const String urlTemplate =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  /// Identifiant envoyé au serveur de tuiles (politique OSM).
  static const String userAgentPackageName = 'fr.patriceleon.champignons_app';

  /// Attribution obligatoire.
  static const String osmAttribution = '© OpenStreetMap contributors';

  static const String osmCopyrightUrl =
      'https://www.openstreetmap.org/copyright';

  static const String tilePolicyUrl =
      'https://operations.osmfoundation.org/policies/tiles/';

  /// Centre par défaut : Niort (Deux-Sèvres).
  static const LatLng defaultCenter = LatLng(46.3237, -0.4590);

  static const double defaultZoom = 13;

  /// Durée pendant laquelle une tuile déjà vue reste en cache local.
  static const Duration tileCacheMaxStale = Duration(days: 30);
}
