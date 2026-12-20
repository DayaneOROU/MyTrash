import 'package:flutter/material.dart'; // Widgets et thèmes Material

class AppTheme {
  // Vert de la marque : à remplacer par la teinte exacte de ton logo
  static const Color primary = Color(0xFF2E7D32);
  // Rouge des poubelles pleines sur la carte
  static const Color reportRed = Color(0xFFD32F2F);

  // Thème global appliqué à toute l'application
  static ThemeData get light => ThemeData(
        useMaterial3: true, // Design Material 3
        // Génère toute la palette de couleurs à partir du vert
        colorScheme: ColorScheme.fromSeed(seedColor: primary),
        scaffoldBackgroundColor: Colors.white, // Fond blanc partout
        // Style commun à tous les boutons principaux
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primary, // Fond vert
            foregroundColor: Colors.white, // Texte blanc
            minimumSize: const Size.fromHeight(52), // Pleine largeur, 52 px de haut
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12), // Coins arrondis
            ),
          ),
        ),
      );
}