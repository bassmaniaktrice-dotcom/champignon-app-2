import 'package:image_picker/image_picker.dart';

/// Prise de photo (appareil) et copie dans le stockage interne de l'appli.
class PhotoService {
  PhotoService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker; // ignore: unused_field

  /// Ouvre l'appareil photo et renvoie le chemin temporaire de l'image.
  Future<String?> takePicture() async {
    // TODO: demander la permission caméra (permission_handler) si besoin,
    // puis _picker.pickImage(source: ImageSource.camera, imageQuality: 85).
    // Renvoyer xFile?.path.
    return null;
  }

  /// TODO: copier [sourcePath] vers le dossier documents de l'appli
  /// (path_provider) et renvoyer le nouveau chemin durable.
  Future<String?> saveToAppDir(String sourcePath) async {
    return null;
  }

  /// TODO: supprimer le fichier photo d'un spot.
  Future<void> deleteFile(String path) async {}
}
