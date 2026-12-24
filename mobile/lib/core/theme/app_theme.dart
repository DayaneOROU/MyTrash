import 'package:material_ui/material_ui.dart';

class AppTheme {
  static const Color primary = Color(0xFF1B5E20);
  static const Color primarySoft = Color(0xFFEEF5EA);
  static const Color background = Color(0xFFF6F9F4);
  static const Color text = Color(0xFF14210F);
  static const Color textMuted = Color(0xFF526052);
  static const Color warning = Color(0xFF8A5300);
  static const Color warningSoft = Color(0xFFFBEBCB);
  static const Color danger = Color(0xFF9B1C1C);
  static const Color dangerSoft = Color(0xFFFBE0DE);

  static const fontFamily = 'Nunito';

  static ThemeData get light => ThemeData(
        useMaterial3: true,
        fontFamily: fontFamily,
        colorScheme: ColorScheme.light(
          primary: primary,
          onPrimary: Colors.white,
          primaryContainer: primarySoft,
          onPrimaryContainer: primary,
          secondary: primary,
          onSecondary: Colors.white,
          tertiary: warning,
          onTertiary: Colors.white,
          error: danger,
          onError: Colors.white,
          errorContainer: dangerSoft,
          onErrorContainer: danger,
          surface: Colors.white,
          onSurface: text,
          onSurfaceVariant: textMuted,
        ),
        scaffoldBackgroundColor: background,
        textTheme: const TextTheme(
          displayLarge: TextStyle(fontWeight: FontWeight.w800, color: text),
          displayMedium: TextStyle(fontWeight: FontWeight.w800, color: text),
          displaySmall: TextStyle(fontWeight: FontWeight.w800, color: text),
          headlineLarge: TextStyle(fontWeight: FontWeight.w800, color: text),
          headlineMedium: TextStyle(fontWeight: FontWeight.w800, color: text),
          headlineSmall: TextStyle(fontWeight: FontWeight.w800, color: text),
          titleLarge: TextStyle(fontWeight: FontWeight.w800, color: text),
          titleMedium: TextStyle(fontWeight: FontWeight.w800, color: text),
          titleSmall: TextStyle(fontWeight: FontWeight.w800, color: text),
          bodyLarge: TextStyle(fontWeight: FontWeight.w400, color: text),
          bodyMedium: TextStyle(fontWeight: FontWeight.w400, color: text),
          bodySmall: TextStyle(fontWeight: FontWeight.w400, color: textMuted),
          labelLarge: TextStyle(fontWeight: FontWeight.w800, color: text),
          labelMedium: TextStyle(fontWeight: FontWeight.w800, color: text),
          labelSmall: TextStyle(fontWeight: FontWeight.w800, color: textMuted),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: background,
          foregroundColor: text,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 1,
          shadowColor: const Color(0xFF14210F).withValues(alpha: 0.08),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            disabledBackgroundColor: primary.withValues(alpha: 0.4),
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
              fontFamily: fontFamily,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            disabledBackgroundColor: primary.withValues(alpha: 0.4),
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
              fontFamily: fontFamily,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: primary,
            side: const BorderSide(color: primary),
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
              fontFamily: fontFamily,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFDCE5D8)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFDCE5D8)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: primary, width: 1.6),
          ),
        ),
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: primary,
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: text,
          contentTextStyle: const TextStyle(
            fontFamily: fontFamily,
            color: Colors.white,
            fontWeight: FontWeight.w400,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          titleTextStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: text,
          ),
          contentTextStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: textMuted,
            height: 1.4,
          ),
        ),
        listTileTheme: const ListTileThemeData(
          iconColor: primary,
          titleTextStyle: TextStyle(
            fontFamily: fontFamily,
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: textMuted,
          ),
          subtitleTextStyle: TextStyle(
            fontFamily: fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w400,
            color: text,
          ),
        ),
        dividerTheme: const DividerThemeData(color: Color(0xFFE4EBE1)),
      );
}
