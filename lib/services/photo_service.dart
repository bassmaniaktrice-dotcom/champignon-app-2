import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

/// Erreur « lisible » : le message est déjà en français et peut être
/// affiché tel quel à l'utilisateur.
class PhotoException implements Exception {
  const PhotoException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Prise de photo (appareil) et copie dans le stockage interne de l'appli.
class PhotoService {
  PhotoService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Ouvre l'appareil photo et renvoie le chemin temporaire de l'image.
  ///
  /// Renvoie `null` si l'utilisateur annule la photo (ce n'est pas une
  /// erreur). Lance une [PhotoException] si la caméra est refusée ou
  /// indisponible.
  Future<String?> takePicture() async {
    // Étape 1 : la permission caméra. Comme le manifeste déclare CAMERA,
    // Android exige qu'elle soit accordée avant d'ouvrir l'appareil photo.
    var status = await Permission.camera.status;
    if (!status.isGranted) {
      status = await Permission.camera.request();
    }
    if (status.isPermanentlyDenied) {
      throw const PhotoException(
        'L’appareil photo est refusé définitivement. Autorise-le dans '
        'Réglages du téléphone → Applis → Champignons → Autorisations.',
      );
    }
    if (!status.isGranted) {
      throw const PhotoException(
        'Sans l’autorisation de l’appareil photo, impossible de créer un spot.',
      );
    }

    // Étape 2 : on ouvre la caméra. `imageQuality` réduit un peu le poids
    // du fichier pour ne pas remplir le téléphone.
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      return file?.path; // null = photo annulée
    } on Exception {
      throw const PhotoException(
        'L’appareil photo n’a pas pu s’ouvrir. Réessaie dans un instant.',
      );
    }
  }

  /// Copie [sourcePath] dans le dossier documents de l'appli
  /// (le fichier temporaire de la caméra peut être effacé par Android)
  /// et renvoie le nouveau chemin durable.
  Future<String> saveToAppDir(String sourcePath) async {
    try {
      final documents = await getApplicationDocumentsDirectory();
      final photosDir = Directory(p.join(documents.path, 'spot_photos'));
      if (!await photosDir.exists()) {
        await photosDir.create(recursive: true);
      }
      final extension = p.extension(sourcePath).isEmpty
          ? '.jpg'
          : p.extension(sourcePath);
      final name = 'spot_${DateTime.now().millisecondsSinceEpoch}$extension';
      final target = p.join(photosDir.path, name);
      await File(sourcePath).copy(target);
      return target;
    } on Exception {
      throw const PhotoException(
        'La photo n’a pas pu être enregistrée sur le téléphone (place insuffisante ?).',
      );
    }
  }

  /// Supprime un fichier photo. Ne plante jamais : si le fichier n'existe
  /// plus, on ne fait rien.
  Future<void> deleteFile(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } on Exception {
      // Pas grave : un fichier orphelin ne gêne pas l'appli.
    }
  }
}
