import 'package:material_ui/material_ui.dart';

class AppColors {
  AppColors._();

  // Calm, eye-friendly warm parchment + sage-emerald palette
  static const Color background = Color(0xFFFAF6EE);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSoft = Color(0xFFF2ECE0);
  static const Color border = Color(0xFFE5DCCB);

  static const Color primary = Color(0xFF1E7A5F);
  static const Color primaryLight = Color(0xFFE6F4EF);
  static const Color primaryDark = Color(0xFF145643);

  static const Color secondary = Color(0xFF3B9A9C);
  static const Color secondaryLight = Color(0xFFE4F4F4);

  static const Color accentGold = Color(0xFFE5A93C);
  static const Color accentGoldLight = Color(0xFFFFF4DC);

  static const Color ink = Color(0xFF1F2D28);
  static const Color inkMuted = Color(0xFF60706A);

  // Recitation feedback colors
  static const Color correct = Color(0xFF1E8E5A);
  static const Color correctBg = Color(0xFFE4F7EE);
  static const Color mistake = Color(0xFFD64545);
  static const Color mistakeBg = Color(0xFFFDEAEA);
  static const Color activeWordBg = Color(0xFFFFF1C9);

  // Color-coded Tajweed rules
  static const Color tajweedMadd = Color(0xFFE07A2B); // المد
  static const Color tajweedGhunnah = Color(0xFF0F8A7E); // الغنة / الإخفاء
  static const Color tajweedQalqalah = Color(0xFF2F6FED); // القلقلة
  static const Color tajweedTafkheem = Color(0xFF7A4BA3); // التفخيم
}

class AppTheme {
  AppTheme._();

  static ThemeData buildTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
      surface: AppColors.background,
      primary: AppColors.primary,
      secondary: AppColors.secondary,
      tertiary: AppColors.accentGold,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: 'Tajawal',
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.ink,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 21,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: AppColors.border, width: 1.1),
        ),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
        titleLarge: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
        titleMedium: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
        bodyLarge: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: AppColors.ink,
        ),
        bodyMedium: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: AppColors.inkMuted,
        ),
      ),
    );
  }
}
