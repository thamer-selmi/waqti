import 'package:flutter/material.dart';
import 'package:waqti/app/theme/colors.dart';

/// Accent color of each app section, available through the theme.
@immutable
class SectionColors extends ThemeExtension<SectionColors> {
  const SectionColors({
    required this.tasks,
    required this.focus,
    required this.habits,
    required this.warning,
  });

  static const light = SectionColors(
    tasks: AppColors.tasks,
    focus: AppColors.focus,
    habits: AppColors.habits,
    warning: AppColors.warning,
  );

  static const dark = SectionColors(
    tasks: AppColors.tasksDark,
    focus: AppColors.focusDark,
    habits: AppColors.habitsDark,
    warning: AppColors.warningDark,
  );

  final Color tasks;
  final Color focus;
  final Color habits;
  final Color warning;

  @override
  SectionColors copyWith({
    Color? tasks,
    Color? focus,
    Color? habits,
    Color? warning,
  }) {
    return SectionColors(
      tasks: tasks ?? this.tasks,
      focus: focus ?? this.focus,
      habits: habits ?? this.habits,
      warning: warning ?? this.warning,
    );
  }

  @override
  SectionColors lerp(ThemeExtension<SectionColors>? other, double t) {
    if (other is! SectionColors) return this;
    return SectionColors(
      tasks: Color.lerp(tasks, other.tasks, t)!,
      focus: Color.lerp(focus, other.focus, t)!,
      habits: Color.lerp(habits, other.habits, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
    );
  }
}

extension SectionColorsContext on BuildContext {
  SectionColors get sectionColors => Theme.of(this).extension<SectionColors>()!;
}

ThemeData sectionTheme(BuildContext context, Color accent) {
  final theme = Theme.of(context);
  final onAccent = theme.brightness == Brightness.dark
      ? const Color(0xFF0B1120)
      : Colors.white;
  return theme.copyWith(
    colorScheme:
        theme.colorScheme.copyWith(primary: accent, onPrimary: onAccent),
  );
}
