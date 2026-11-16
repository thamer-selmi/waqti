import 'package:flutter/material.dart';
import 'package:waqti/app/theme/colors.dart';
import 'package:waqti/app/theme/section_colors.dart';

abstract final class AppTheme {
  static const _latinFont = 'Inter';
  static const _arabicFont = 'Cairo';

  static final ThemeData light = _build(Brightness.light);
  static final ThemeData dark = _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.tasks,
      brightness: brightness,
    ).copyWith(
      primary: isDark ? AppColors.tasksDark : AppColors.tasks,
      onPrimary: isDark ? AppColors.backgroundDark : Colors.white,
      surface: isDark ? AppColors.surfaceDark : AppColors.surface,
      onSurface: isDark ? AppColors.onSurfaceDark : AppColors.onSurface,
      onSurfaceVariant: isDark ? AppColors.mutedDark : AppColors.muted,
      outline: isDark ? AppColors.outlineDark : AppColors.outline,
      error: isDark ? AppColors.errorDark : AppColors.error,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor:
          isDark ? AppColors.backgroundDark : AppColors.background,
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        elevation: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      extensions: [isDark ? SectionColors.dark : SectionColors.light],
    );
  }

  /// Uses Cairo for Arabic and Inter for everything else.
  static Widget withLocaleFont(BuildContext context, Widget child) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(
          fontFamily: isArabic ? _arabicFont : _latinFont,
        ),
      ),
      child: child,
    );
  }
}
