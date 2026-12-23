import 'package:flutter/material.dart';

/// Joey's dark theme: deep ink-blue layers with the brand cyan as the accent.
class AppTheme {
  static const _bg = Color(0xFF0B0F17);
  static const _surface = Color(0xFF121826);
  static const _raised = Color(0xFF1A2232);
  static const _line = Color(0xFF273147);
  static const _accent = Color(0xFF4FE3F0);

  static RoundedRectangleBorder _rounded(double r) =>
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(r));

  static OutlineInputBorder _field(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: width),
      );

  static ThemeData dark() {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: _accent,
          brightness: Brightness.dark,
        ).copyWith(
          primary: _accent,
          onPrimary: const Color(0xFF00252A),
          primaryContainer: const Color(0xFF123F4C),
          onPrimaryContainer: const Color(0xFFD5FAFF),
          surface: _bg,
          surfaceContainerLowest: _bg,
          surfaceContainerLow: _surface,
          surfaceContainer: _surface,
          surfaceContainerHigh: _raised,
          surfaceContainerHighest: const Color(0xFF222C40),
          outline: const Color(0xFF4A5670),
          outlineVariant: _line,
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: _bg,
      dividerColor: _line,
      appBarTheme: const AppBarTheme(
        backgroundColor: _bg,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: _surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: _line),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: _raised,
        shape: _rounded(24),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: _surface,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(color: _raised, shape: _rounded(16)),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: _raised,
        contentTextStyle: const TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: _rounded(14),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: _surface,
        border: _field(_line),
        enabledBorder: _field(_line),
        focusedBorder: _field(_accent, 1.5),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(shape: _rounded(14)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(shape: _rounded(14)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(shape: _rounded(14)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: _accent,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        shape: _rounded(18),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: _raised,
        side: const BorderSide(color: _line),
        shape: _rounded(12),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: Colors.white70,
        shape: _rounded(16),
      ),
    );
  }
}
