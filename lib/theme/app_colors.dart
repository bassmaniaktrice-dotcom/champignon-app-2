import 'package:flutter/material.dart';

/// Palette de l'application (v1.0).
///
/// - [mossGreen] : boutons et icônes actives (vert mousse)
/// - [barkBrown] : titres (brun écorce)
/// - [offWhite] : fond d'écran (blanc cassé)
/// - [cream] : fond des cartes (crème)
class AppColors {
  AppColors._();

  /// Vert mousse — actions et éléments actifs.
  static const Color mossGreen = Color(0xFF4A7C59);

  /// Vert mousse plus foncé — états pressés / AppBar contrastée.
  static const Color mossGreenDark = Color(0xFF3A6247);

  /// Brun écorce — titres et textes d'accent.
  static const Color barkBrown = Color(0xFF6B3E26);

  /// Brun écorce plus foncé.
  static const Color barkBrownDark = Color(0xFF4A2C1A);

  /// Blanc cassé — fond de l'application.
  static const Color offWhite = Color(0xFFF6F1E8);

  /// Crème — fond des cartes et des panneaux.
  static const Color cream = Color(0xFFF3E6C4);

  /// Encre — texte courant, lisible sur blanc cassé et crème.
  static const Color ink = Color(0xFF2C241C);
}
