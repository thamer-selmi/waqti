import 'package:flutter/material.dart';
import 'package:waqti/app/theme/section_colors.dart';
import 'package:waqti/core/utils/l10n_extension.dart';
import 'package:waqti/core/widgets/section_placeholder.dart';

class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context) => SectionPlaceholder(
        title: context.l10n.tabHabits,
        icon: Icons.repeat_rounded,
        color: context.sectionColors.habits,
      );
}
