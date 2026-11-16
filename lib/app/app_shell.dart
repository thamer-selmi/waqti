import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:waqti/app/theme/section_colors.dart';
import 'package:waqti/core/utils/l10n_extension.dart';

/// Bottom navigation. Each tab keeps its own stack and scroll state.
class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.sectionColors;
    final index = navigationShell.currentIndex;
    // Home and Tasks share the primary accent.
    final accents = [colors.tasks, colors.focus, colors.tasks, colors.habits];
    final accent = accents[index];

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        indicatorColor: accent.withValues(alpha: 0.16),
        onDestinationSelected: (i) =>
            navigationShell.goBranch(i, initialLocation: i == index),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: accent),
            label: l10n.tabHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.timer_outlined),
            selectedIcon: Icon(Icons.timer_rounded, color: accent),
            label: l10n.tabFocus,
          ),
          NavigationDestination(
            icon: const Icon(Icons.task_alt_outlined),
            selectedIcon: Icon(Icons.task_alt_rounded, color: accent),
            label: l10n.tabTasks,
          ),
          NavigationDestination(
            icon: const Icon(Icons.repeat_rounded),
            selectedIcon: Icon(Icons.repeat_rounded, color: accent),
            label: l10n.tabHabits,
          ),
        ],
      ),
    );
  }
}
