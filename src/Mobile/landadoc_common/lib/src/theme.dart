import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

// The web apps' palette (LandaDocTheme / landadoc-shell.css), with the mobile look: soft blue-grey
// background, white rounded cards, pill-shaped fields, buttons and chips
const brandBlue = Color(0xFF2563EB);
const brandCard = Color(0xFF3B7DE4);   // the big "next appointment" card
const brandText = Color(0xFF1E293B);
const brandMuted = Color(0xFF64748B);
const brandSoft = Color(0xFFEEF4FF);
const brandBackground = Color(0xFFF1F5FB);
const cardRadius = 22.0;

ThemeData landaDocTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: brandBlue, primary: brandBlue, surface: Colors.white);
  const pill = StadiumBorder();
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: brandBackground,
    appBarTheme: const AppBarTheme(
      backgroundColor: brandBackground,
      foregroundColor: brandText,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(color: brandText, fontSize: 18, fontWeight: FontWeight.w600),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(cardRadius)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: brandBlue, width: 1.5)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), shape: pill, textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48), shape: pill, side: const BorderSide(color: Color(0xFFCBD5E1))),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(side: BorderSide(color: Colors.transparent)),
      side: BorderSide.none,
      backgroundColor: Colors.white,
      selectedColor: brandBlue,
      showCheckmark: false,
      labelStyle: WidgetStateTextStyle.resolveWith((states) => TextStyle(
            color: states.contains(WidgetState.selected) ? Colors.white : brandText,
            fontWeight: FontWeight.w500,
          )),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(style: SegmentedButton.styleFrom(shape: pill)),
    listTileTheme: const ListTileThemeData(iconColor: brandMuted),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(cardRadius))),
    ),
    dialogTheme: DialogThemeData(backgroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(cardRadius))),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

// French first, English available
const landaDocLocales = [Locale('fr'), Locale('en')];
const landaDocLocalizations = <LocalizationsDelegate<dynamic>>[
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];
