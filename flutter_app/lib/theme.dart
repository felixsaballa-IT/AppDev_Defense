import 'package:flutter/material.dart';

// SUNN logo palette sampled from the supplied image.
const Color kNavy = Color(0xFF082D46);
const Color kGold = Color(0xFFE6B51A);
const Color kPaper = Color(0xFFFFFEFA);
const Color kInk = Color(0xFF173344);
const Color kMuted = Color(0xFF647783);

ThemeData buildAppTheme() => ThemeData(
  useMaterial3: true,
  scaffoldBackgroundColor: kPaper,
  colorScheme: ColorScheme.fromSeed(
    seedColor: kNavy,
    primary: kNavy,
    secondary: kGold,
    surface: kPaper,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: kNavy,
    foregroundColor: Colors.white,
    centerTitle: false,
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFD8E0E2)),
    ),
  ),
  cardTheme: CardThemeData(
    color: Colors.white,
    elevation: 1,
    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
  ),
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: Colors.white,
    indicatorColor: kGold.withValues(alpha: 0.25),
    labelTextStyle: WidgetStateProperty.all(
      const TextStyle(fontWeight: FontWeight.w600),
    ),
  ),
);
