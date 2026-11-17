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
    final scheme = Theme.of(context).colorScheme;

    final destinations = [
      _AppDestination(
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
        label: l10n.tabHome,
      ),
      _AppDestination(
        icon: Icons.timer_outlined,
        selectedIcon: Icons.timer_rounded,
        label: l10n.tabFocus,
      ),
      _AppDestination(
        icon: Icons.task_alt_outlined,
        selectedIcon: Icons.task_alt_rounded,
        label: l10n.tabTasks,
      ),
      _AppDestination(
        icon: Icons.repeat_rounded,
        selectedIcon: Icons.repeat_rounded,
        label: l10n.tabHabits,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        void onDestinationSelected(int next) {
          navigationShell.goBranch(next, initialLocation: next == index);
        }

        if (constraints.maxWidth >= 760) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: index,
                  onDestinationSelected: onDestinationSelected,
                  labelType: NavigationRailLabelType.all,
                  useIndicator: true,
                  indicatorColor: accent.withValues(alpha: 0.14),
                  backgroundColor: scheme.surface,
                  minWidth: 80,
                  groupAlignment: -0.35,
                  selectedIconTheme: IconThemeData(color: accent),
                  unselectedIconTheme:
                      IconThemeData(color: scheme.onSurfaceVariant),
                  selectedLabelTextStyle: TextStyle(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                  unselectedLabelTextStyle: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                  leading: Padding(
                    padding: const EdgeInsetsDirectional.only(top: 16),
                    child: Icon(
                      Icons.hourglass_top_rounded,
                      size: 28,
                      color: colors.focus,
                    ),
                  ),
                  destinations: [
                    for (final destination in destinations)
                      NavigationRailDestination(
                        icon: Icon(destination.icon),
                        selectedIcon: Icon(destination.selectedIcon),
                        label: Text(destination.label),
                      ),
                  ],
                ),
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: scheme.outlineVariant,
                ),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1280),
                      child: navigationShell,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          body: navigationShell,
          bottomNavigationBar: NavigationBarTheme(
            data: NavigationBarThemeData(
              backgroundColor: scheme.surface,
              surfaceTintColor: Colors.transparent,
              indicatorColor: accent.withValues(alpha: 0.14),
              elevation: 0,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              labelTextStyle: WidgetStateProperty.resolveWith((states) {
                final selected = states.contains(WidgetState.selected);
                return TextStyle(
                  color: selected ? accent : scheme.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 12,
                );
              }),
            ),
            child: NavigationBar(
              selectedIndex: index,
              onDestinationSelected: onDestinationSelected,
              destinations: [
                for (final destination in destinations)
                  NavigationDestination(
                    icon: Icon(destination.icon),
                    selectedIcon: Icon(destination.selectedIcon, color: accent),
                    label: destination.label,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AppDestination {
  const _AppDestination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}
