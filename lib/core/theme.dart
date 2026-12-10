import 'package:material_ui/material_ui.dart';

/// Brand colours: indigo (Ajrakh / bandhani) with a saffron accent.
///
/// The main colour is deliberately not red, amber or green, because those
/// three carry meaning on every screen (see [BalanceColors]). Saffron is for
/// small highlights, not for text on a light page.
class BrandColors {
  const BrandColors._();

  static const Color indigo = Color(0xFF2C3E7B);
  static const Color indigoSoft = Color(0xFFE1E6F6);
  static const Color indigoDeep = Color(0xFF16214A);
  static const Color saffron = Color(0xFFE38B1C);
  static const Color saffronSoft = Color(0xFFFBE8CF);
  static const Color page = Color(0xFFFAF8F3);
  static const Color navBar = Color(0xFFF1F3FA);
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: BrandColors.indigo).copyWith(
    primary: BrandColors.indigo,
    onPrimary: Colors.white,
    primaryContainer: BrandColors.indigoSoft,
    onPrimaryContainer: BrandColors.indigoDeep,
    secondary: BrandColors.saffron,
    onSecondary: const Color(0xFF2A1A05),
    secondaryContainer: BrandColors.saffronSoft,
    onSecondaryContainer: const Color(0xFF4A2A05),
    surface: Colors.white,
    onSurface: const Color(0xFF1A1D29),
    onSurfaceVariant: const Color(0xFF555B70),
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: BrandColors.page,
    surfaceContainer: BrandColors.navBar,
    surfaceContainerHigh: Colors.white,
    surfaceContainerHighest: const Color(0xFFECEFF8),
    outline: const Color(0xFF6B7085),
    outlineVariant: const Color(0xFFD5D9E8),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamilyFallback: const ['NotoSansGujarati'],
    scaffoldBackgroundColor: BrandColors.page,
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: BrandColors.navBar,
      indicatorColor: scheme.primaryContainer,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? scheme.onPrimaryContainer
              : const Color(0xFF5A5F78),
        ),
      ),
    ),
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
      errorMaxLines: 3,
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
