/**
 * lib/app/theme.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Thème visuel global de l'application (Dark Mode #0D0D0D).
 * ─────────────────────────────────────────────────────────────────────────────
 */

import 'package:flutter/material.dart';
import '../core/constants.dart';

final ThemeData appTheme = ThemeData(
  brightness: Brightness.dark,
  primaryColor: AppConstants.COULEUR_GAIN,
  scaffoldBackgroundColor: AppConstants.COULEUR_FOND,
  colorScheme: const ColorScheme.dark(
    primary: AppConstants.COULEUR_GAIN,
    secondary: AppConstants.COULEUR_NEUTRE,
    error: AppConstants.COULEUR_PERTE,
    surface: AppConstants.COULEUR_ACCENT,
  ),
  fontFamily: 'Roboto',
  appBarTheme: const AppBarTheme(
    backgroundColor: AppConstants.COULEUR_ACCENT,
    elevation: 0,
    centerTitle: true,
    titleTextStyle: TextStyle(
      color: Colors.white,
      fontSize: 20,
      fontWeight: FontWeight.bold,
    ),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      foregroundColor: Colors.black,
      backgroundColor: AppConstants.COULEUR_GAIN,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: AppConstants.COULEUR_ACCENT,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Colors.white24),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Colors.white24),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppConstants.COULEUR_GAIN),
    ),
  ),
);
