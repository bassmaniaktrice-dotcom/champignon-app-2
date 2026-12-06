import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../models/track_point.dart';
import '../models/track_session.dart';
import '../services/database_service.dart';
import '../services/track_thumbnail_service.dart';

/// Ce que la carte affiche des sorties passées.
enum TrackDisplayMode {
  /// Aucun tracé de sortie (le suivi en direct reste visible).
  none,

  /// Une seule sortie, cadrée sur l'écran.
  consult,

  /// Toutes les sorties superposées, une couleur par sortie.
  history,
}

/// Une sortie à dessiner sur la carte.
class DisplayedTrack {
  const DisplayedTrack({required this.session, required this.points});

  final TrackSession session;
  final List<LatLng> points;
}

/// Résultat de « enregistrer la sortie » : [message] est affiché dans un
/// SnackBar. [finished] vaut `true` quand le tracé en direct peut disparaître.
class SessionSaveResult {
  const SessionSaveResult({required this.message, required this.finished});

  final String message;
  final bool finished;
}

/// Sorties terminées : sauvegarde à l'arrêt du suivi, liste, suppression,
/// et choix de ce que la carte affiche (rien / consultation / historique).
class SessionsProvider extends ChangeNotifier {
  SessionsProvider({
    required DatabaseService database,
    required TrackThumbnailService thumbnails,
  })  : _database = database,
        _thumbnails = thumbnails;

  final DatabaseService _database;
  final TrackThumbnailService _thumbnails;

  List<TrackSession> _sessions = const [];
  bool _loading = false;
  String? _error;

  TrackDisplayMode _mode = TrackDisplayMode.none;
  TrackSession? _selected;

  /// Points déjà lus en base, par `outing_id` (évite de relire à chaque fois).
  final Map<String, List<LatLng>> _tracks = {};

  /// Augmente à chaque fois que la carte doit se recadrer sur les tracés.
  int _fitVersion = 0;

  List<TrackSession> get sessions => _sessions;
  bool get loading => _loading;
  String? get error => _error;
  TrackDisplayMode get mode => _mode;
  TrackSession? get selected => _selected;
  int get fitVersion => _fitVersion;

  /// Charge les sorties depuis SQLite (au démarrage de l'appli).
  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _sessions = await _database.getSessions();
    } on Exception {
      _error = 'Impossible de charger les sorties.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Enregistre la sortie qui vient de s'arrêter.
  ///
  /// Moins de 2 points : rien n'est gardé (les points isolés sont effacés).
  /// Ne lance jamais d'exception : tout problème devient un message.
  Future<SessionSaveResult> saveSession(
    String? outingId,
    List<TrackPoint> points,
  ) async {
    // Étape 1 : un parcours a besoin d'au moins 2 points.
    if (outingId == null || points.length < 2) {
      if (outingId != null) {
        try {
          await _database.deleteOuting(outingId);
        } on Exception {
          // Pas grave : quelques points orphelins ne gênent pas l'appli.
        }
      }
      return const SessionSaveResult(
        message:
            'Parcours trop court (moins de 2 points GPS) : aucune sortie enregistrée.',
        finished: true,
      );
    }

    try {
      // Étape 2 : distance totale (somme des petits segments).
      final distanceKm = totalDistanceKm(points.map((p) => p.latLng).toList());

      // Étape 3 : miniature du tracé (si elle échoue, on continue sans).
      final thumbnailPath = await _thumbnails.createThumbnail(
        outingId: outingId,
        points: points,
      );

      // Étape 4 : on enregistre le résumé dans la table `sessions`.
      final session = await _database.insertSession(
        TrackSession(
          outingId: outingId,
          date: points.first.recordedAt,
          distanceKm: distanceKm,
          pointCount: points.length,
          thumbnailPath: thumbnailPath,
        ),
      );
      _sessions = [session, ..._sessions];
      _tracks[outingId] = points.map((p) => p.latLng).toList();
      notifyListeners();

      final km = distanceKm.toStringAsFixed(2).replaceAll('.', ',');
      return SessionSaveResult(
        message: 'Sortie enregistrée : $km km.',
        finished: true,
      );
    } on Exception {
      // Les points restent en base et le tracé reste affiché : on peut réessayer.
      return const SessionSaveResult(
        message: 'La sortie n’a pas pu être enregistrée. Réessaie.',
        finished: false,
      );
    }
  }

  /// Supprime une sortie (ligne, points, miniature). Renvoie `false` si échec.
  Future<bool> delete(TrackSession session) async {
    try {
      await _database.deleteSession(session);
      _sessions = _sessions.where((s) => s.id != session.id).toList();
      _tracks.remove(session.outingId);
      if (_selected?.id == session.id) {
        _selected = null;
      }
      notifyListeners();
      return true;
    } on Exception {
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // Affichage sur la carte
  // ---------------------------------------------------------------------------

  /// Mode consultation sur une sortie : un seul tracé, cadré.
  Future<void> showSession(TrackSession session) async {
    await _ensureTrack(session);
    _selected = session;
    _mode = TrackDisplayMode.consult;
    _fitVersion++;
    notifyListeners();
  }

  /// Mode consultation sans changer la sortie choisie (sélecteur de la carte).
  void showConsultMode() {
    _mode = TrackDisplayMode.consult;
    if (_selected != null) _fitVersion++;
    notifyListeners();
  }

  /// Mode historique : toutes les sorties superposées.
  Future<void> showHistory() async {
    for (final session in _sessions) {
      await _ensureTrack(session);
    }
    _mode = TrackDisplayMode.history;
    _fitVersion++;
    notifyListeners();
  }

  /// Retire les tracés de sorties de la carte.
  void hide() {
    _mode = TrackDisplayMode.none;
    _selected = null;
    notifyListeners();
  }

  /// Tracés à dessiner selon le mode.
  List<DisplayedTrack> get displayedTracks {
    switch (_mode) {
      case TrackDisplayMode.none:
        return const [];
      case TrackDisplayMode.consult:
        final session = _selected;
        final points = session == null ? null : _tracks[session.outingId];
        if (session == null || points == null || points.length < 2) {
          return const [];
        }
        return [DisplayedTrack(session: session, points: points)];
      case TrackDisplayMode.history:
        return [
          for (final session in _sessions)
            if ((_tracks[session.outingId]?.length ?? 0) >= 2)
              DisplayedTrack(
                session: session,
                points: _tracks[session.outingId]!,
              ),
        ];
    }
  }

  /// Tous les points affichés, pour cadrer la carte dessus.
  List<LatLng> get fitPoints => [
        for (final track in displayedTracks) ...track.points,
      ];

  Future<void> _ensureTrack(TrackSession session) async {
    if (_tracks.containsKey(session.outingId)) return;
    try {
      final points = await _database.getTrackPoints(session.outingId);
      _tracks[session.outingId] = points.map((p) => p.latLng).toList();
    } on Exception {
      _tracks[session.outingId] = const [];
    }
  }

  // ---------------------------------------------------------------------------
  // Calcul de distance
  // ---------------------------------------------------------------------------

  /// Distance totale en km : somme des distances (Haversine) entre points
  /// consécutifs.
  @visibleForTesting
  static double totalDistanceKm(List<LatLng> points) {
    var meters = 0.0;
    for (var i = 1; i < points.length; i++) {
      meters += _haversineMeters(points[i - 1], points[i]);
    }
    return meters / 1000;
  }

  static double _haversineMeters(LatLng a, LatLng b) {
    const earthRadius = 6371000.0; // rayon moyen de la Terre, en mètres
    double rad(double deg) => deg * math.pi / 180;
    final dLat = rad(b.latitude - a.latitude);
    final dLon = rad(b.longitude - a.longitude);
    final h = math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(a.latitude)) *
            math.cos(rad(b.latitude)) *
            math.pow(math.sin(dLon / 2), 2);
    return 2 * earthRadius * math.asin(math.min(1, math.sqrt(h)));
  }
}
