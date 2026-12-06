import 'dart:io';

import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:http_cache_file_store/http_cache_file_store.dart';
import 'package:path_provider/path_provider.dart';

/// Cache local des tuiles déjà affichées (pas de téléchargement massif).
///
/// Compatible avec la politique OSM : on ne précharge pas une région,
/// on mémorise seulement ce que l'utilisateur a déjà fait défiler
/// avec une connexion. Voir lib/config/map_config.dart.
class TileCacheService {
  TileCacheService();

  CacheStore? _store;

  /// Dossier et store de cache, créés une seule fois.
  Future<CacheStore> getStore() async {
    final existing = _store;
    if (existing != null) return existing;
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}${Platform.pathSeparator}map_tiles';
    _store = FileCacheStore(path);
    return _store!;
  }

  /// TODO: mesurer / afficher le poids du cache dans les réglages.
  Future<int?> cacheSizeBytes() async => null;

  /// TODO: vider le dossier de tuiles (bouton dans les réglages).
  Future<void> clear() async {
    await _store?.clean();
  }
}
