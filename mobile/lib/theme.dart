import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Same palette as the web dashboard.
class C {
  static const yellow = Color(0xFFFFC107);
  static const orange = Color(0xFFF5A524);
  static const amber = Color(0xFFF28A00);
  static const amberBg = Color(0xFFFFF5DF);
  static const ink = Color(0xFF18202F);
  static const body = Color(0xFF475467);
  static const muted = Color(0xFF7D879C);
  static const line = Color(0xFFE9EDF5);
  static const bg = Color(0xFFF7F8FB);
  static const dark = Color(0xFF202B3C);
  static const green = Color(0xFF168947);
  static const greenBg = Color(0xFFEAF8EF);
  static const red = Color(0xFFF04458);
  static const redDark = Color(0xFFD92D3F);
  static const redBg = Color(0xFFFFF0F1);
  static const blue = Color(0xFF3D70CA);
  static const blueBg = Color(0xFFEEF4FF);
}

OutlineInputBorder _border(Color color, [double width = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: color, width: width),
    );

ThemeData buildTheme() {
  final base = ThemeData(useMaterial3: true, brightness: Brightness.light);
  return base.copyWith(
    scaffoldBackgroundColor: C.bg,
    colorScheme: base.colorScheme.copyWith(
      primary: C.yellow,
      onPrimary: C.ink,
      surface: Colors.white,
      onSurface: C.ink,
      error: C.red,
    ),
    textTheme: GoogleFonts.poppinsTextTheme(base.textTheme).apply(bodyColor: C.ink, displayColor: C.ink),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: _border(const Color(0xFFDFE4EE)),
      enabledBorder: _border(const Color(0xFFDFE4EE)),
      focusedBorder: _border(C.orange, 1.5),
      hintStyle: const TextStyle(color: Color(0xFF98A1B3)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: C.yellow,
        foregroundColor: C.ink,
        minimumSize: const Size(0, 46),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF344054),
        side: const BorderSide(color: Color(0xFFCCD3DF)),
        minimumSize: const Size(0, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.all(Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? C.yellow : const Color(0xFFD5DBE6),
      ),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(), // square corners, like the web delete popup
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: C.ink,
      contentTextStyle: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
    dividerColor: C.line,
  );
}
