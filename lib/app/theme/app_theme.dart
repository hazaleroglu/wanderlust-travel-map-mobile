import 'package:flutter/material.dart';

abstract final class AppColors {
  static const background = Color(0xFF061525);
  static const surface = Color(0xFF0B2238);
  static const card = Color(0xFF102B45);
  static const cardHover = Color(0xFF1F2B42);
  static const primary = Color(0xFF08CFE8);
  static const secondary = Color(0xFF42E5F5);
  static const cyan = Color(0xFF08CFE8);
  static const green = Color(0xFF20D6A3);
  static const violet = Color(0xFF8A63F6);
  static const coral = Color(0xFFFF6B70);
  static const gold = Color(0xFFFFC857);
  static const textPrimary = Color(0xFFF1F5F9);
  static const textSecondary = Color(0xFF94A3B8);
  static const textMuted = Color(0xFF64748B);
  static const border = Color(0x1A94A3B8);
}

/// The product-wide type scale. UI text must use one of these semantic roles
/// instead of introducing screen-specific font sizes or weights.
abstract final class AppTypography {
  static const hero = TextStyle(
    fontSize: 32,
    height: 1.08,
    fontWeight: FontWeight.w900,
    letterSpacing: -.6,
  );
  static const display = TextStyle(
    fontSize: 28,
    height: 1.1,
    fontWeight: FontWeight.w900,
    letterSpacing: -.45,
  );
  static const screenTitle = TextStyle(
    fontSize: 24,
    height: 1.15,
    fontWeight: FontWeight.w800,
    letterSpacing: -.3,
  );
  static const sectionTitle = TextStyle(
    fontSize: 20,
    height: 1.2,
    fontWeight: FontWeight.w800,
    letterSpacing: -.2,
  );
  static const cardTitle = TextStyle(
    fontSize: 16,
    height: 1.25,
    fontWeight: FontWeight.w800,
  );
  static const bodyLarge = TextStyle(
    fontSize: 16,
    height: 1.45,
    fontWeight: FontWeight.w400,
  );
  static const body = TextStyle(
    fontSize: 14,
    height: 1.4,
    fontWeight: FontWeight.w400,
  );
  static const bodyStrong = TextStyle(
    fontSize: 14,
    height: 1.4,
    fontWeight: FontWeight.w700,
  );
  static const supporting = TextStyle(
    fontSize: 12,
    height: 1.35,
    fontWeight: FontWeight.w400,
  );
  static const label = TextStyle(
    fontSize: 12,
    height: 1.2,
    fontWeight: FontWeight.w700,
  );
  static const labelStrong = TextStyle(
    fontSize: 12,
    height: 1.2,
    fontWeight: FontWeight.w800,
  );
  static const caption = TextStyle(
    fontSize: 10,
    height: 1.2,
    fontWeight: FontWeight.w700,
  );
  static const button = TextStyle(
    fontSize: 14,
    height: 1.2,
    fontWeight: FontWeight.w800,
  );
  static const emojiSmall = TextStyle(fontSize: 20);

  /// Passport stamps are drawn at a 92 pt design size and scaled as a whole.
  static const stampCode = TextStyle(
    fontSize: 15,
    height: 1.05,
    fontWeight: FontWeight.w800,
    letterSpacing: .4,
  );
  static const stampName = TextStyle(
    fontSize: 10,
    height: 1.05,
    fontWeight: FontWeight.w800,
    letterSpacing: .4,
  );
  static const stampDate = TextStyle(
    fontSize: 9,
    height: 1.05,
    fontWeight: FontWeight.w600,
  );
  static const emojiMedium = TextStyle(fontSize: 24);
  static const emojiLarge = TextStyle(fontSize: 40);
  static const emojiHero = TextStyle(fontSize: 80);

  static TextTheme textTheme(Color primary, Color secondary) => TextTheme(
        displayLarge: hero.copyWith(color: primary),
        displayMedium: display.copyWith(color: primary),
        headlineLarge: screenTitle.copyWith(color: primary),
        headlineMedium: sectionTitle.copyWith(color: primary),
        titleLarge: sectionTitle.copyWith(color: primary),
        titleMedium: cardTitle.copyWith(color: primary),
        bodyLarge: bodyLarge.copyWith(color: primary),
        bodyMedium: body.copyWith(color: primary),
        bodySmall: supporting.copyWith(color: secondary),
        labelLarge: button.copyWith(color: primary),
        labelMedium: label.copyWith(color: secondary),
        labelSmall: caption.copyWith(color: secondary),
      );
}

abstract final class AppTheme {
  static const _seed = AppColors.primary;

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.light,
      surface: const Color(0xFFF7FAFC),
    ).copyWith(
      primary: const Color(0xFF007F91),
      secondary: const Color(0xFF087F63),
      surface: const Color(0xFFF7FAFC),
      onSurface: const Color(0xFF102033),
      outline: const Color(0xFFD2DEE8),
      surfaceContainerHighest: const Color(0xFFE7F0F5),
    );
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFF2F7FA),
      useMaterial3: true,
      fontFamily: 'Inter',
      textTheme: AppTypography.textTheme(
        const Color(0xFF102033),
        const Color(0xFF526579),
      ),
      dividerColor: scheme.outline,
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFFFDFEFF),
        indicatorColor: AppColors.cyan.withValues(alpha: .16),
        labelTextStyle: const WidgetStatePropertyAll(
          TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
        ),
      ),
      popupMenuTheme: const PopupMenuThemeData(color: Color(0xFFFFFFFF)),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: scheme.primary),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          foregroundColor: const Color(0xFF061525),
          backgroundColor: AppColors.cyan,
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: AppTypography.button,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outline),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: Colors.white,
        modalBarrierColor: Colors.black26,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF102B45),
        contentTextStyle: const TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        hintStyle: const TextStyle(color: Color(0xFF64748B)),
        labelStyle: const TextStyle(color: Color(0xFF475569)),
        prefixIconColor: const Color(0xFF475569),
        suffixIconColor: const Color(0xFF475569),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
    );
  }

  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.dark,
      surface: AppColors.surface,
    ).copyWith(
      primary: AppColors.primary,
      secondary: AppColors.cyan,
      primaryContainer: AppColors.card,
      onPrimaryContainer: AppColors.textPrimary,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      surfaceContainerLowest: AppColors.background,
      surfaceContainerLow: AppColors.surface,
      surfaceContainer: AppColors.surface,
      surfaceContainerHigh: AppColors.card,
      surfaceContainerHighest: AppColors.card,
      outline: AppColors.textMuted,
      outlineVariant: AppColors.border,
    );
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      useMaterial3: true,
      fontFamily: 'Inter',
      textTheme: AppTypography.textTheme(
        AppColors.textPrimary,
        AppColors.textSecondary,
      ),
      dividerColor: AppColors.border,
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface.withValues(alpha: .94),
        indicatorColor: AppColors.cyan.withValues(alpha: .18),
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
        ),
      ),
      iconTheme: const IconThemeData(color: AppColors.textPrimary),
      popupMenuTheme: const PopupMenuThemeData(
        color: AppColors.card,
        textStyle: TextStyle(color: AppColors.textPrimary),
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: AppColors.surface,
        modalBarrierColor: Colors.black54,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.secondary),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          foregroundColor: AppColors.background,
          backgroundColor: AppColors.cyan,
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: AppTypography.button,
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.card,
        contentTextStyle: TextStyle(color: AppColors.textPrimary),
        behavior: SnackBarBehavior.floating,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.card.withValues(alpha: .9),
        hintStyle: const TextStyle(color: AppColors.textMuted),
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        floatingLabelStyle: const TextStyle(color: AppColors.secondary),
        helperStyle: const TextStyle(color: AppColors.textSecondary),
        errorStyle: const TextStyle(color: Color(0xFFFF8A8A)),
        prefixIconColor: AppColors.textSecondary,
        suffixIconColor: AppColors.textSecondary,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
    );
  }
}
