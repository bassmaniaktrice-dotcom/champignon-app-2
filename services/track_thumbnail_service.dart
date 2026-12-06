import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:latlong2/latlong.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/track_point.dart';
import '../theme/app_colors.dart';

/// Fabrique la miniature d'une sortie : un petit dessin du parcours.
///
/// Choix volontaire : on dessine le tracé nous-mêmes (Canvas) sur un fond
/// crème, sans fond de carte. C'est simple, rapide et ça marche hors ligne ;
/// pas besoin de télécharger de tuiles OpenStreetMap pour une miniature.
class TrackThumbnailService {
  TrackThumbnailService();

  static const int width = 480;
  static const int height = 320;
  static const double _padding = 40;

  /// Crée le PNG dans le dossier documents et renvoie son chemin.
  /// Renvoie `null` si le dessin échoue (la sortie est alors enregistrée
  /// sans miniature, ce n'est pas bloquant).
  Future<String?> createThumbnail({
    required String outingId,
    required List<TrackPoint> points,
  }) async {
    if (points.length < 2) return null;
    try {
      final bytes = await renderPng(points.map((pt) => pt.latLng).toList());

      final documents = await getApplicationDocumentsDirectory();
      final dir = Directory(p.join(documents.path, 'session_thumbs'));
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final file = File(p.join(dir.path, 'outing_$outingId.png'));
      await file.writeAsBytes(bytes, flush: true);
      return file.path;
    } on Exception {
      return null;
    }
  }

  /// Dessine le parcours et le renvoie en PNG.
  @visibleForTesting
  Future<Uint8List> renderPng(List<LatLng> track) async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(
      recorder,
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    );

    // Fond crème et fine bordure.
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      ui.Paint()..color = AppColors.cream,
    );
    canvas.drawRect(
      const ui.Rect.fromLTWH(1, 1, width - 2.0, height - 2.0),
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.barkBrown.withValues(alpha: 0.25),
    );

    final offsets = _project(track);

    // Le trait du parcours (brun écorce), puis départ et arrivée.
    final path = ui.Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (final point in offsets.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(
      path,
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = ui.StrokeCap.round
        ..strokeJoin = ui.StrokeJoin.round
        ..isAntiAlias = true
        ..color = AppColors.barkBrown,
    );
    _drawDot(canvas, offsets.first, AppColors.mossGreen); // départ
    _drawDot(canvas, offsets.last, AppColors.barkBrownDark); // arrivée

    final picture = recorder.endRecording();
    final image = await picture.toImage(width, height);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();
    if (data == null) {
      throw StateError('Encodage PNG impossible');
    }
    return data.buffer.asUint8List();
  }

  void _drawDot(ui.Canvas canvas, ui.Offset center, ui.Color color) {
    canvas.drawCircle(center, 11, ui.Paint()..color = const ui.Color(0xFFFFFFFF));
    canvas.drawCircle(center, 8, ui.Paint()..color = color);
  }

  /// Convertit des latitudes / longitudes en pixels, tracé centré et
  /// proportions respectées (la longitude est raccourcie selon la latitude).
  List<ui.Offset> _project(List<LatLng> track) {
    var minLat = track.first.latitude;
    var maxLat = minLat;
    var minLon = track.first.longitude;
    var maxLon = minLon;
    for (final point in track) {
      minLat = math.min(minLat, point.latitude);
      maxLat = math.max(maxLat, point.latitude);
      minLon = math.min(minLon, point.longitude);
      maxLon = math.max(maxLon, point.longitude);
    }

    final lonFactor = math.cos((minLat + maxLat) / 2 * math.pi / 180);
    final spanX = (maxLon - minLon) * lonFactor;
    final spanY = maxLat - minLat;

    final availableW = width - 2 * _padding;
    final availableH = height - 2 * _padding;
    // Parcours quasi immobile : on évite la division par zéro.
    final scaleX = spanX > 1e-9 ? availableW / spanX : double.infinity;
    final scaleY = spanY > 1e-9 ? availableH / spanY : double.infinity;
    var scale = math.min(scaleX, scaleY);
    if (scale.isInfinite) scale = 1;

    final drawnW = spanX * scale;
    final drawnH = spanY * scale;
    final offsetX = (width - drawnW) / 2;
    final offsetY = (height - drawnH) / 2;

    return [
      for (final point in track)
        ui.Offset(
          offsetX + (point.longitude - minLon) * lonFactor * scale,
          // Le nord est en haut : l'axe vertical est inversé.
          offsetY + (maxLat - point.latitude) * scale,
        ),
    ];
  }
}
