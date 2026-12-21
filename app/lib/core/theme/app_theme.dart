import 'package:flutter/material.dart';

/// Semantic color tokens matching Figma `My-Lib Tokens` for both
/// Shelf Dark (#0D1311) and Warm Library Light (#F6F4EF).
@immutable
class MyLibColors extends ThemeExtension<MyLibColors> {
  const MyLibColors({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.brand,
    required this.brandSoft,
    required this.discount,
    required this.discountSoft,
    required this.textPrimary,
    required this.textMuted,
    required this.success,
    required this.warning,
    required this.heroStart,
    required this.heroEnd,
    required this.onBrand,
    required this.shadow,
  });

  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color brand;
  final Color brandSoft;
  final Color discount;
  final Color discountSoft;
  final Color textPrimary;
  final Color textMuted;
  final Color success;
  final Color warning;
  final Color heroStart;
  final Color heroEnd;
  final Color onBrand;
  final Color shadow;

  static const shelfDark = MyLibColors(
    background: Color(0xFF0D1311),
    surface: Color(0xFF16201D),
    surfaceAlt: Color(0xFF1E2C28),
    border: Color(0xFF283A35),
    brand: Color(0xFF2FA88B),
    brandSoft: Color(0xFF1A3A32),
    discount: Color(0xFFEC6E45),
    discountSoft: Color(0xFF3A231B),
    textPrimary: Color(0xFFEDF4F1),
    textMuted: Color(0xFF8DA39C),
    success: Color(0xFF3BC49E),
    warning: Color(0xFFF0B44C),
    heroStart: Color(0xFF14382F),
    heroEnd: Color(0xFF0D1F1B),
    onBrand: Color(0xFF071612),
    shadow: Color(0x66000000),
  );

  static const warmLibraryLight = MyLibColors(
    background: Color(0xFFF6F4EF),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFEDE9DF),
    border: Color(0xFFDED8CB),
    brand: Color(0xFF165B4C),
    brandSoft: Color(0xFFDDECE8),
    discount: Color(0xFFD95F3B),
    discountSoft: Color(0xFFF8E4DD),
    textPrimary: Color(0xFF16221F),
    textMuted: Color(0xFF5D6E69),
    success: Color(0xFF1B7A62),
    warning: Color(0xFFB7791F),
    heroStart: Color(0xFF165B4C),
    heroEnd: Color(0xFF0E3E34),
    onBrand: Color(0xFFFFFFFF),
    shadow: Color(0x1A1B2A26),
  );

  @override
  MyLibColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceAlt,
    Color? border,
    Color? brand,
    Color? brandSoft,
    Color? discount,
    Color? discountSoft,
    Color? textPrimary,
    Color? textMuted,
    Color? success,
    Color? warning,
    Color? heroStart,
    Color? heroEnd,
    Color? onBrand,
    Color? shadow,
  }) {
    return MyLibColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      border: border ?? this.border,
      brand: brand ?? this.brand,
      brandSoft: brandSoft ?? this.brandSoft,
      discount: discount ?? this.discount,
      discountSoft: discountSoft ?? this.discountSoft,
      textPrimary: textPrimary ?? this.textPrimary,
      textMuted: textMuted ?? this.textMuted,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      heroStart: heroStart ?? this.heroStart,
      heroEnd: heroEnd ?? this.heroEnd,
      onBrand: onBrand ?? this.onBrand,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  MyLibColors lerp(ThemeExtension<MyLibColors>? other, double t) {
    if (other is! MyLibColors) return this;
    return MyLibColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      border: Color.lerp(border, other.border, t)!,
      brand: Color.lerp(brand, other.brand, t)!,
      brandSoft: Color.lerp(brandSoft, other.brandSoft, t)!,
      discount: Color.lerp(discount, other.discount, t)!,
      discountSoft: Color.lerp(discountSoft, other.discountSoft, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      heroStart: Color.lerp(heroStart, other.heroStart, t)!,
      heroEnd: Color.lerp(heroEnd, other.heroEnd, t)!,
      onBrand: Color.lerp(onBrand, other.onBrand, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}

extension MyLibThemeContext on BuildContext {
  MyLibColors get palette =>
      Theme.of(this).extension<MyLibColors>() ?? MyLibColors.shelfDark;

  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}

class AppTheme {
  const AppTheme._();

  static const String uiFontFamily = 'Plus Jakarta Sans';
  static const String coverFontFamily = 'Merriweather';

  static TextStyle coverTitle({
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
    double? height,
  }) {
    return TextStyle(
      fontFamily: coverFontFamily,
      fontFamilyFallback: const ['Georgia', 'serif'],
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height ?? 1.25,
    );
  }

  static ThemeData get dark => _build(
        brightness: Brightness.dark,
        palette: MyLibColors.shelfDark,
      );

  static ThemeData get light => _build(
        brightness: Brightness.light,
        palette: MyLibColors.warmLibraryLight,
      );

  static ThemeData _build({
    required Brightness brightness,
    required MyLibColors palette,
  }) {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: palette.brand,
      brightness: brightness,
    );
    final colorScheme = baseScheme.copyWith(
      primary: palette.brand,
      onPrimary: palette.onBrand,
      secondary: palette.discount,
      onSecondary: Colors.white,
      surface: palette.surface,
      onSurface: palette.textPrimary,
      surfaceContainerHighest: palette.surfaceAlt,
      outline: palette.border,
      outlineVariant: palette.border,
      error: const Color(0xFFE05252),
    );

    final baseTextTheme = ThemeData(brightness: brightness).textTheme.apply(
          fontFamily: uiFontFamily,
          bodyColor: palette.textPrimary,
          displayColor: palette.textPrimary,
        );

    final textTheme = baseTextTheme.copyWith(
      displaySmall: baseTextTheme.displaySmall?.copyWith(
        fontFamily: coverFontFamily,
        fontFamilyFallback: const ['Georgia', 'serif'],
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
      ),
      headlineMedium: baseTextTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      headlineSmall: baseTextTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      titleMedium: baseTextTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(
        color: palette.textPrimary,
        height: 1.4,
      ),
      bodySmall: baseTextTheme.bodySmall?.copyWith(
        color: palette.textMuted,
      ),
      labelLarge: baseTextTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      fontFamily: uiFontFamily,
      scaffoldBackgroundColor: palette.background,
      canvasColor: palette.background,
      cardColor: palette.surface,
      dividerColor: palette.border,
      textTheme: textTheme,
      extensions: [palette],
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        foregroundColor: palette.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: palette.textPrimary,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: palette.border,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surfaceAlt,
        hintStyle: TextStyle(color: palette.textMuted),
        labelStyle: TextStyle(color: palette.textMuted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: palette.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: palette.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: palette.brand, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.brand,
          foregroundColor: palette.onBrand,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.textPrimary,
          side: BorderSide(color: palette.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: palette.surfaceAlt,
        selectedColor: palette.brandSoft,
        side: BorderSide(color: palette.border),
        labelStyle: TextStyle(
          color: palette.textPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: palette.surface,
        indicatorColor: palette.brandSoft,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? palette.brand : palette.textMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? palette.brand : palette.textMuted,
            size: 22,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.surfaceAlt,
        contentTextStyle: TextStyle(color: palette.textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: palette.brand,
        foregroundColor: palette.onBrand,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? palette.onBrand
              : palette.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? palette.brand
              : palette.surfaceAlt;
        }),
        trackOutlineColor: WidgetStateProperty.all(palette.border),
      ),
    );
  }
}
