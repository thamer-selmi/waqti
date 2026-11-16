import 'package:flutter/material.dart';
import 'package:waqti/app/theme/section_colors.dart';
import 'package:waqti/core/utils/l10n_extension.dart';
import 'package:waqti/core/widgets/section_placeholder.dart';

class FocusScreen extends StatelessWidget {
  const FocusScreen({super.key});

  @override
  Widget build(BuildContext context) => SectionPlaceholder(
        title: context.l10n.tabFocus,
        icon: Icons.timer_rounded,
        color: context.sectionColors.focus,
      );
}
