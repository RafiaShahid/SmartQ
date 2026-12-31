import 'package:flutter/material.dart';

// Soft pink & coral palette inspired by the mockup
const coral = Color(0xFFE8636B);
const coralDark = Color(0xFFC94B53);
const blushBg = Color(0xFFFFF4F4);
const outerBg = Color(0xFFF6DCDD);
const softPink = Color(0xFFFCE6E7);
const cardBorder = Color(0xFFF3D2D5);
const ink = Color(0xFF3A1F22);
const muted = Color(0xFF8C666B);
const liveGreen = Color(0xFF34A866);
const infoBlue = Color(0xFF3B82D6);
const starAmber = Color(0xFFF2B632);

const headerGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFFEE7B81), coral],
);

const softCardGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFFFFFFFF), Color(0xFFFDEEEE)],
);

// Formats a token number like C-025 based on org or service name
String formatTokenCode(int number, {String? label}) {
  final source = (label ?? 'T').trim();
  final letter = source.isEmpty ? 'T' : source[0].toUpperCase();
  return '$letter-${number.toString().padLeft(3, '0')}';
}

final appTheme = () {
  final cardShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(20),
    side: const BorderSide(color: cardBorder, width: 1),
  );
  const pillShape = StadiumBorder();
  final filledStyle = ButtonStyle(
    backgroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) return const Color(0xFFEBC3C6);
      return coral;
    }),
    foregroundColor: const WidgetStatePropertyAll(Colors.white),
    minimumSize: const WidgetStatePropertyAll(Size(120, 50)),
    elevation: const WidgetStatePropertyAll(0),
    shape: const WidgetStatePropertyAll(pillShape),
    textStyle: const WidgetStatePropertyAll(
      TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    ),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: coral,
      primary: coral,
      surface: Colors.white,
    ),
    scaffoldBackgroundColor: blushBg,
    appBarTheme: const AppBarTheme(
      backgroundColor: blushBg,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: ink,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: coral,
      unselectedLabelColor: muted,
      indicatorColor: coral,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 2,
      shadowColor: const Color(0x1AB84A52),
      margin: const EdgeInsets.only(bottom: 12),
      shape: cardShape,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: softPink,
      hintStyle: const TextStyle(color: muted, fontSize: 14),
      labelStyle: const TextStyle(color: muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: const BorderSide(color: cardBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: const BorderSide(color: cardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: const BorderSide(color: coral, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(style: filledStyle),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: coral,
        side: const BorderSide(color: coral),
        minimumSize: const Size(120, 48),
        shape: pillShape,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: coral),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: softPink,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 11,
          fontWeight:
              s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? coral : muted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? coral : muted,
          size: 22,
        ),
      ),
    ),
    textTheme: const TextTheme(
      bodyMedium: TextStyle(color: ink),
      bodyLarge: TextStyle(color: ink),
      titleMedium: TextStyle(color: ink, fontWeight: FontWeight.w700),
    ),
  );
}();
