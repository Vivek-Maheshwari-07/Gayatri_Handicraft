import 'package:material_ui/material_ui.dart';

/// Deep red and gold, taken from the Gayatri Handicraft picture.
ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF9A2A2A),
    secondary: const Color(0xFFB8860B),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamilyFallback: const ['NotoSansGujarati'],
    scaffoldBackgroundColor: const Color(0xFFFFFBF5),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      filled: true,
      fillColor: Colors.white,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
  );
}

/// Colours used for balances so every screen shows them the same way.
class BalanceColors {
  const BalanceColors._();

  /// Owner has to pay the karigar.
  static const Color toPay = Color(0xFFB3261E);

  /// Advance paid to the karigar.
  static const Color advance = Color(0xFF8A5A00);

  static const Color settled = Color(0xFF2E7D32);
}
