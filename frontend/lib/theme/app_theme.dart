import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color primary = Color(0xFF00BFFF);
  static const Color primaryDark = Color(0xFF009ACD);
  static const Color primaryLight = Color(0xFF33CCFF);
  static const Color surface = Color(0xFF0F0F11);
  static const Color surfaceRaised = Color(0xFF161618);
  static const Color surfaceOverlay = Color(0xFF1A1A1D);
  static const Color muted = Color(0xFF9AA0A6);
  static const Color success = Color(0xFF4ADE80);
  static const Color warning = Color(0xFFFBBF24);
  static const Color error = Color(0xFFF87171);
  static const Color divider = Color(0x1AFFFFFF);

  static const double radiusXs = 4;
  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 20;
  static const double radius2xl = 24;
  static const double radiusFull = 999;

  static const EdgeInsets paddingXs = EdgeInsets.all(4);
  static const EdgeInsets paddingSm = EdgeInsets.all(8);
  static const EdgeInsets paddingMd = EdgeInsets.all(16);
  static const EdgeInsets paddingLg = EdgeInsets.all(24);
  static const EdgeInsets paddingXl = EdgeInsets.all(32);

  static const Space space4 = Space(4);
  static const Space space8 = Space(8);
  static const Space space12 = Space(12);
  static const Space space16 = Space(16);
  static const Space space20 = Space(20);
  static const Space space24 = Space(24);
  static const Space space32 = Space(32);
  static const Space space40 = Space(40);
  static const Space space48 = Space(48);

  static const double elevationLow = 0;
  static const double elevationMedium = 1;
  static const double elevationHigh = 2;

  static BoxShadow get shadowLow => BoxShadow(
    color: Colors.black.withAlpha(13),
    blurRadius: 8,
    offset: const Offset(0, 2),
  );

  static BoxShadow get shadowMedium => BoxShadow(
    color: Colors.black.withAlpha(20),
    blurRadius: 12,
    offset: const Offset(0, 4),
  );

  static BoxShadow get shadowHigh => BoxShadow(
    color: Colors.black.withAlpha(26),
    blurRadius: 16,
    offset: const Offset(0, 8),
  );

  static List<BoxShadow> get shadowsSoft => [shadowLow, shadowMedium];
  static List<BoxShadow> get shadowsMedium => [shadowMedium, shadowHigh];

  static BorderSide get borderSubtle => const BorderSide(color: divider, width: 1);
  static BorderSide get borderFaint => const BorderSide(color: Color(0x0DFFFFFF), width: 0.5);

  static final TextTheme textTheme = GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme).copyWith(
    displayLarge: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme).displayLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5, color: Colors.white),
    displayMedium: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme).displayMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.5, color: Colors.white),
    headlineLarge: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme).headlineLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3, color: Colors.white),
    headlineMedium: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme).headlineMedium?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -0.2, color: Colors.white),
    headlineSmall: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme).headlineSmall?.copyWith(fontWeight: FontWeight.w600, color: Colors.white),
    titleLarge: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme).titleLarge?.copyWith(fontWeight: FontWeight.w600, color: Colors.white),
    titleMedium: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme).titleMedium?.copyWith(fontWeight: FontWeight.w500, color: Colors.white),
    titleSmall: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme).titleSmall?.copyWith(fontWeight: FontWeight.w500, color: Colors.white),
    bodyLarge: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme).bodyLarge?.copyWith(fontWeight: FontWeight.w400, color: Colors.white, letterSpacing: 0.2),
    bodyMedium: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme).bodyMedium?.copyWith(fontWeight: FontWeight.w400, color: Colors.white, letterSpacing: 0.2),
    bodySmall: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme).bodySmall?.copyWith(fontWeight: FontWeight.w400, color: Colors.white70, letterSpacing: 0.2),
    labelLarge: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme).labelLarge?.copyWith(fontWeight: FontWeight.w600, color: Colors.white),
    labelMedium: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme).labelMedium?.copyWith(fontWeight: FontWeight.w500, color: Colors.white70),
    labelSmall: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme).labelSmall?.copyWith(fontWeight: FontWeight.w500, color: Colors.white60),
  );

  static ThemeData lightTheme() => darkTheme();
  static ThemeData darkTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.dark,
      surface: surface,
      error: error,
    ).copyWith(
      primary: primary,
      surface: surface,
      surfaceContainer: surfaceOverlay,
      surfaceContainerHighest: surfaceRaised,
      outline: const Color(0x33FFFFFF),
      onSurface: Colors.white,
      onSurfaceVariant: Colors.white70,
    );

    final baseTextTheme = GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme);

    final textTheme = TextTheme(
      displayLarge: baseTextTheme.displayLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
        color: Colors.white,
      ),
      displayMedium: baseTextTheme.displayMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        color: Colors.white,
      ),
      headlineLarge: baseTextTheme.headlineLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: Colors.white,
      ),
      headlineMedium: baseTextTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: Colors.white,
      ),
      headlineSmall: baseTextTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
        color: Colors.white,
      ),
      titleMedium: baseTextTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w500,
        color: Colors.white,
      ),
      titleSmall: baseTextTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w500,
        color: Colors.white,
      ),
      bodyLarge: baseTextTheme.bodyLarge?.copyWith(
        fontWeight: FontWeight.w400,
        color: Colors.white,
        letterSpacing: 0.2,
      ),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(
        fontWeight: FontWeight.w400,
        color: Colors.white,
        letterSpacing: 0.2,
      ),
      bodySmall: baseTextTheme.bodySmall?.copyWith(
        fontWeight: FontWeight.w400,
        color: Colors.white70,
        letterSpacing: 0.2,
      ),
      labelLarge: baseTextTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
      labelMedium: baseTextTheme.labelMedium?.copyWith(
        fontWeight: FontWeight.w500,
        color: Colors.white70,
      ),
      labelSmall: baseTextTheme.labelSmall?.copyWith(
        fontWeight: FontWeight.w500,
        color: Colors.white60,
      ),
    );

    return ThemeData(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: surface,
      useMaterial3: true,
      textTheme: textTheme,
      fontFamily: GoogleFonts.poppins().fontFamily,
      cardColor: surfaceOverlay,
      cardTheme: CardThemeData(
        color: surfaceOverlay,
        elevation: elevationLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          side: borderSubtle,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.black,
          elevation: elevationLow,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMd)),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: error,
          side: const BorderSide(color: error),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMd)),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: textTheme.labelMedium,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withAlpha(13),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: Color(0x1AFFFFFF)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: error, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: textTheme.labelMedium,
        hintStyle: textTheme.bodySmall?.copyWith(color: Colors.white38),
        prefixIconColor: primary,
      ),
      dividerTheme: const DividerThemeData(
        color: divider,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        minVerticalPadding: 12,
      ),
      dividerColor: divider,
      splashColor: primary.withAlpha(26),
      highlightColor: primary.withAlpha(13),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: primary,
        unselectedItemColor: Colors.white54,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: textTheme.headlineSmall,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surfaceOverlay,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusXl)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceOverlay,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusLg)),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceOverlay,
        contentTextStyle: textTheme.bodyMedium,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusSm)),
      ),
    );
  }
}

class Space extends EdgeInsets {
  const Space(super.value) : super.all();

  static EdgeInsets symmetric({double? horizontal, double? vertical}) {
    if (horizontal != null && vertical != null) {
      return EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical);
    } else if (horizontal != null) {
      return EdgeInsets.symmetric(horizontal: horizontal);
    } else if (vertical != null) {
      return EdgeInsets.symmetric(vertical: vertical);
    }
    return EdgeInsets.zero;
  }

  static EdgeInsets only({
    double top = 0,
    double right = 0,
    double bottom = 0,
    double left = 0,
  }) {
    return EdgeInsets.only(top: top, right: right, bottom: bottom, left: left);
  }
}
