import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:waqti/app/app_shell.dart';
import 'package:waqti/features/habits/presentation/habits_screen.dart';
import 'package:waqti/features/home/presentation/home_screen.dart';
import 'package:waqti/features/pomodoro/presentation/focus_screen.dart';
import 'package:waqti/features/settings/presentation/settings_screen.dart';
import 'package:waqti/features/tasks/presentation/tasks_screen.dart';

abstract final class AppRoutes {
  static const home = '/home';
  static const focus = '/focus';
  static const tasks = '/tasks';
  static const habits = '/habits';
  static const settings = '/home/settings';
}

final routerProvider = Provider<GoRouter>((ref) {
  final rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

  final router = GoRouter(
    navigatorKey: rootKey,
    initialLocation: AppRoutes.home,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
                routes: [
                  // Full-screen: opened above the bottom navigation bar.
                  GoRoute(
                    path: 'settings',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) => const SettingsScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.focus,
                builder: (context, state) => const FocusScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.tasks,
                builder: (context, state) => const TasksScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.habits,
                builder: (context, state) => const HabitsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
