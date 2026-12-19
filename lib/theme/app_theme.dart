import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Fournisseur de thème (Crème Papier par défaut, Mode sombre en option)
class ThemeProvider extends ChangeNotifier {
  static const String _prefKey = 'smartbudget_dark_mode';
  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  ThemeProvider() {
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isDark = prefs.getBool(_prefKey) ?? false;
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> toggleDarkMode(bool enabled) async {
    _themeMode = enabled ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey, enabled);
    } catch (_) {}
  }
}

/// Système de design officiel SmartBudget BF (Refonte Stitch — Crème Papier & Vert Bourse)
class AppTheme {
  // ── Couleurs principales (Stitch Design System) ────────────────────────────
  static const Color vertBourse = Color(0xFF116A42);
  static const Color vertProfond = Color(0xFF0B4D2F);
  static const Color ocreEnergie = Color(0xFFDF7524);
  static const Color encreExpresso = Color(0xFF1E1813);
  static const Color cremePapier = Color(0xFFF7F4EC);
  static const Color blancPur = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFF3F1E9);
  static const Color bordurePapier = Color(0xFFE5DFD3);
  static const Color grisCafe = Color(0xFF5C554E);
  static const Color rougeAlerte = Color(0xFFC83E37);

  // ── Conteneurs Pastels & On-Pastels ────────────────────────────────────────
  static const Color pastelVert = Color(0xFFE6F4EC);
  static const Color onPastelVert = Color(0xFF0B4D2F);
  static const Color pastelOcre = Color(0xFFFDF0E6);
  static const Color onPastelOcre = Color(0xFF984800);
  static const Color pastelGris = Color(0xFFEFECE4);
  static const Color onPastelGris = Color(0xFF5C554E);
  static const Color pastelRouge = Color(0xFFFBECEB);
  static const Color onPastelRouge = Color(0xFF93000A);

  // ── Palette Mode Sombre harmonisée (Expresso Chaud) ────────────────────────
  static const Color darkSurface = Color(0xFF141210);
  static const Color darkSurfaceContainer = Color(0xFF1E1B18);
  static const Color darkSurfaceContainerLow = Color(0xFF282420);
  static const Color darkOutline = Color(0xFF352F29);
  static const Color darkOnSurface = Color(0xFFF5F1E8);
  static const Color darkOnSurfaceVariant = Color(0xFFB5ACA2);
  static const Color darkPastelVert = Color(0xFF163325);
  static const Color darkOnPastelVert = Color(0xFF7CE0AE);
  static const Color darkPastelOcre = Color(0xFF362213);
  static const Color darkOnPastelOcre = Color(0xFFFFB47B);
  static const Color darkPastelRouge = Color(0xFF3A1A18);
  static const Color darkOnPastelRouge = Color(0xFFFF9B96);

  // ── Alias sémantiques rétrocompatibles ─────────────────────────────────────
  static const Color primaryTeal = vertBourse;
  static const Color primaryLight = Color(0xFF1C8A58);
  static const Color accent = ocreEnergie;
  static const Color income = vertBourse;
  static const Color expense = rougeAlerte;
  static const Color warning = ocreEnergie;
  static const Color danger = rougeAlerte;

  // ── Rayons & Espacements ───────────────────────────────────────────────────
  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 20;
  static const double pageMargin = 16;
  static const double cardPadding = 16;

  static const List<FontFeature> tabularFigures = [FontFeature.tabularFigures()];

  // ── Helpers contextuels (Light / Dark) ─────────────────────────────────────
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color surface(BuildContext context) =>
      isDark(context) ? darkSurface : cremePapier;

  static Color card(BuildContext context) =>
      isDark(context) ? darkSurfaceContainer : blancPur;

  static Color cardLow(BuildContext context) =>
      isDark(context) ? darkSurfaceContainerLow : surfaceContainerLow;

  static Color border(BuildContext context) =>
      isDark(context) ? darkOutline : bordurePapier;

  static Color textPrimary(BuildContext context) =>
      isDark(context) ? darkOnSurface : encreExpresso;

  static Color textMuted(BuildContext context) =>
      isDark(context) ? darkOnSurfaceVariant : grisCafe;

  static Color greenPillBg(BuildContext context) =>
      isDark(context) ? darkPastelVert : pastelVert;

  static Color greenPillFg(BuildContext context) =>
      isDark(context) ? darkOnPastelVert : onPastelVert;

  static Color ocrePillBg(BuildContext context) =>
      isDark(context) ? darkPastelOcre : pastelOcre;

  static Color ocrePillFg(BuildContext context) =>
      isDark(context) ? darkOnPastelOcre : onPastelOcre;

  static Color redPillBg(BuildContext context) =>
      isDark(context) ? darkPastelRouge : pastelRouge;

  static Color redPillFg(BuildContext context) =>
      isDark(context) ? darkOnPastelRouge : onPastelRouge;

  // ── Décorations de cartes ──────────────────────────────────────────────────
  static BoxDecoration cardDecoration(BuildContext context,
      {double radius = radiusLg, Color? backgroundColor, Color? borderColor}) {
    return BoxDecoration(
      color: backgroundColor ?? card(context),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ?? border(context),
        width: 1,
      ),
    );
  }

  static BoxDecoration heroCardDecoration({bool isAlert = false}) {
    final bg = isAlert ? rougeAlerte : vertBourse;
    return BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(radiusLg),
      boxShadow: [
        BoxShadow(
          color: bg.withValues(alpha: 0.22),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }

  // ── Typographie (Plus Jakarta Sans + Inter) ────────────────────────────────
  static TextStyle displayLg({Color? color}) => GoogleFonts.plusJakartaSans(
        fontSize: 32,
        height: 1.18,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        color: color,
        fontFeatures: tabularFigures,
      );

  static TextStyle displayLgMobile({Color? color}) =>
      GoogleFonts.plusJakartaSans(
        fontSize: 28,
        height: 1.2,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        color: color,
        fontFeatures: tabularFigures,
      );

  static TextStyle headlineLg({Color? color}) => GoogleFonts.plusJakartaSans(
        fontSize: 22,
        height: 1.27,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.25,
        color: color,
      );

  static TextStyle headlineMd({Color? color}) => GoogleFonts.plusJakartaSans(
        fontSize: 18,
        height: 1.33,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.15,
        color: color,
      );

  static TextStyle titleMd({Color? color, bool tabular = false}) =>
      GoogleFonts.plusJakartaSans(
        fontSize: 16,
        height: 1.35,
        fontWeight: FontWeight.w700,
        color: color,
        fontFeatures: tabular ? tabularFigures : null,
      );

  static TextStyle bodyLg({Color? color}) => GoogleFonts.inter(
        fontSize: 15,
        height: 1.45,
        fontWeight: FontWeight.w500,
        color: color,
      );

  static TextStyle bodyMd({Color? color, bool tabular = false}) =>
      GoogleFonts.inter(
        fontSize: 14,
        height: 1.43,
        fontWeight: FontWeight.w400,
        color: color,
        fontFeatures: tabular ? tabularFigures : null,
      );

  static TextStyle bodySm({Color? color, bool tabular = false}) =>
      GoogleFonts.inter(
        fontSize: 12,
        height: 1.45,
        fontWeight: FontWeight.w400,
        color: color,
        fontFeatures: tabular ? tabularFigures : null,
      );

  static TextStyle labelLg({Color? color, bool tabular = false}) =>
      GoogleFonts.inter(
        fontSize: 14,
        height: 1.4,
        fontWeight: FontWeight.w600,
        color: color,
        fontFeatures: tabular ? tabularFigures : null,
      );

  static TextStyle labelMd({Color? color, bool tabular = false}) =>
      GoogleFonts.inter(
        fontSize: 12,
        height: 1.33,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        color: color,
        fontFeatures: tabular ? tabularFigures : null,
      );

  static TextStyle badgeSm({Color? color}) => GoogleFonts.inter(
        fontSize: 11,
        height: 1.2,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.6,
        color: color,
      );

  // ── Composants UI partagés ─────────────────────────────────────────────────
  static Widget brandTitle(BuildContext context, {double fontSize = 18}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'SmartBudget',
          style: GoogleFonts.plusJakartaSans(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
            color: textPrimary(context),
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: ocreEnergie,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            'BF',
            style: badgeSm(color: encreExpresso),
          ),
        ),
      ],
    );
  }

  static Widget iconBoxButton({
    required BuildContext context,
    required IconData icon,
    required VoidCallback onTap,
    String? tooltip,
    Color? backgroundColor,
    Color? iconColor,
    Color? borderColor,
    Widget? badge,
  }) {
    final btn = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(radiusMd),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: backgroundColor ?? card(context),
          borderRadius: BorderRadius.circular(radiusMd),
          border: borderColor == Colors.transparent
              ? null
              : Border.all(color: borderColor ?? border(context)),
        ),
        child: Icon(
          icon,
          size: 20,
          color: iconColor ?? textPrimary(context),
        ),
      ),
    );

    final wrapped = badge == null
        ? btn
        : Stack(
            clipBehavior: Clip.none,
            children: [
              btn,
              Positioned(top: -5, right: -5, child: badge),
            ],
          );

    return tooltip != null ? Tooltip(message: tooltip, child: wrapped) : wrapped;
  }

  static void showSnackBar(
    BuildContext context,
    String message, {
    bool isError = false,
    bool isWarning = false,
  }) {
    final bg = isError
        ? rougeAlerte
        : isWarning
            ? ocreEnergie
            : vertBourse;
    final fg = isWarning ? encreExpresso : blancPur;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: labelLg(color: fg),
        ),
        backgroundColor: bg,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // ── ThemeData Light (Crème Papier — Par défaut) ────────────────────────────
  static ThemeData get lightTheme {
    final baseText = GoogleFonts.interTextTheme();
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: cremePapier,
      primaryColor: vertBourse,
      colorScheme: const ColorScheme.light(
        primary: vertBourse,
        onPrimary: blancPur,
        secondary: vertProfond,
        onSecondary: blancPur,
        tertiary: ocreEnergie,
        onTertiary: encreExpresso,
        surface: blancPur,
        onSurface: encreExpresso,
        onSurfaceVariant: grisCafe,
        outline: bordurePapier,
        error: rougeAlerte,
        onError: blancPur,
      ),
      textTheme: baseText.apply(
        bodyColor: encreExpresso,
        displayColor: encreExpresso,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: cremePapier,
        foregroundColor: encreExpresso,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: headlineMd(color: encreExpresso),
      ),
      cardTheme: CardThemeData(
        color: blancPur,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          side: const BorderSide(color: bordurePapier),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: vertBourse,
          foregroundColor: blancPur,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
          textStyle: labelLg(color: blancPur),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: encreExpresso,
          side: const BorderSide(color: bordurePapier),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
          textStyle: labelLg(color: encreExpresso),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cremePapier,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: bordurePapier),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: bordurePapier),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: vertBourse, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: rougeAlerte),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: rougeAlerte, width: 1.8),
        ),
        hintStyle: bodyMd(color: grisCafe),
        labelStyle: labelMd(color: grisCafe),
      ),
      dividerTheme: const DividerThemeData(
        color: bordurePapier,
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: blancPur,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
        ),
      ),
    );
  }

  // ── ThemeData Dark (Expresso Chaud — Optionnel) ────────────────────────────
  static ThemeData get darkTheme {
    final baseText = GoogleFonts.interTextTheme(ThemeData.dark().textTheme);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkSurface,
      primaryColor: vertBourse,
      colorScheme: const ColorScheme.dark(
        primary: vertBourse,
        onPrimary: blancPur,
        secondary: vertProfond,
        onSecondary: blancPur,
        tertiary: ocreEnergie,
        onTertiary: encreExpresso,
        surface: darkSurfaceContainer,
        onSurface: darkOnSurface,
        onSurfaceVariant: darkOnSurfaceVariant,
        outline: darkOutline,
        error: rougeAlerte,
        onError: blancPur,
      ),
      textTheme: baseText.apply(
        bodyColor: darkOnSurface,
        displayColor: darkOnSurface,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: darkSurface,
        foregroundColor: darkOnSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: headlineMd(color: darkOnSurface),
      ),
      cardTheme: CardThemeData(
        color: darkSurfaceContainer,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          side: const BorderSide(color: darkOutline),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: vertBourse,
          foregroundColor: blancPur,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
          textStyle: labelLg(color: blancPur),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: darkOnSurface,
          side: const BorderSide(color: darkOutline),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
          textStyle: labelLg(color: darkOnSurface),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkSurface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: darkOutline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: darkOutline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: vertBourse, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: rougeAlerte),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: rougeAlerte, width: 1.8),
        ),
        hintStyle: bodyMd(color: darkOnSurfaceVariant),
        labelStyle: labelMd(color: darkOnSurfaceVariant),
      ),
      dividerTheme: const DividerThemeData(
        color: darkOutline,
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: darkSurfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
        ),
      ),
    );
  }
}
