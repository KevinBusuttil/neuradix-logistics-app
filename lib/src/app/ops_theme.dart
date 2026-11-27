import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class OpsColors {
  static const ink = Color(0xFF183438);
  static const teal = Color(0xFF1E6E72);
  static const mint = Color(0xFF8FD3C1);
  static const amber = Color(0xFFF4B942);
  static const canvas = Color(0xFFF2F5F1);
  static const paper = Color(0xFFFFFEFA);
  static const line = Color(0xFFD5DED8);
  static const danger = Color(0xFFB83B45);
}

ThemeData buildOpsTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: OpsColors.teal,
      primary: OpsColors.teal,
      secondary: OpsColors.amber,
      surface: OpsColors.paper,
      error: OpsColors.danger,
    ),
  );
  return base.copyWith(
    scaffoldBackgroundColor: OpsColors.canvas,
    textTheme: GoogleFonts.ibmPlexSansTextTheme(
      base.textTheme,
    ).apply(bodyColor: OpsColors.ink, displayColor: OpsColors.ink),
    cardTheme: const CardTheme(
      color: OpsColors.paper,
      elevation: 0,
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: OpsColors.paper,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: OpsColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: OpsColors.line),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: OpsColors.teal,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: GoogleFonts.ibmPlexSans(fontWeight: FontWeight.w700),
      ),
    ),
    navigationRailTheme: const NavigationRailThemeData(
      backgroundColor: OpsColors.paper,
      indicatorColor: OpsColors.mint,
      selectedIconTheme: IconThemeData(color: OpsColors.ink),
      selectedLabelTextStyle: TextStyle(
        color: OpsColors.ink,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
