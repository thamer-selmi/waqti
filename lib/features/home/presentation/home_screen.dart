import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:waqti/app/router.dart';
import 'package:waqti/app/theme/section_colors.dart';
import 'package:waqti/core/utils/l10n_extension.dart';
import 'package:waqti/domain/entities/habit_item.dart';
import 'package:waqti/domain/entities/task_item.dart';
import 'package:waqti/domain/usecases/habit_statistics.dart';
import 'package:waqti/features/productivity/providers/productivity_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final data = ref.watch(productivityProvider);
    final today = DateTime.now();
    final dayStart = DateTime(today.year, today.month, today.day);
    final dueTasks = data.tasks.where((task) {
      if (task.isDone || task.dueAt == null) return false;
      final due = task.dueAt!;
      return !DateTime(due.year, due.month, due.day).isAfter(dayStart);
    }).toList()
      ..sort((first, second) => first.dueAt!.compareTo(second.dueAt!));
    final dueHabits =
        data.habits.where((habit) => habit.occursOn(today)).toList();
    final focusMinutes = data.sessions
        .where((session) => _sameDay(session.endedAt, today))
        .fold<int>(
          0,
          (total, session) => total + session.durationSeconds ~/ 60,
        );
    final bestHabitStreak = data.habits.fold<int>(0, (longest, habit) {
      if (habit.archivedAt != null) return longest;
      final streak = currentStreak(habit, today);
      return streak > longest ? streak : longest;
    });
    final locale = Localizations.localeOf(context).toString();
    final date = DateFormat.yMMMMEEEEd(locale).format(today);
    final color = context.sectionColors.tasks;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appName),
        actions: [
          IconButton(
            tooltip: l10n.settings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(AppRoutes.settings),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 28),
        children: [
          Text(
            date,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 4),
          Text(l10n.tagline, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 10.0;
              final columns = constraints.maxWidth >= 560 ? 3 : 2;
              final width =
                  (constraints.maxWidth - gap * (columns - 1)) / columns;
              final metrics = <Widget>[
                _DashboardMetric(
                  icon: Icons.timer_outlined,
                  color: context.sectionColors.focus,
                  value: '$focusMinutes',
                  label: l10n.focusMinutes,
                  suffix: l10n.minutesShort,
                ),
                _DashboardMetric(
                  icon: Icons.checklist_rounded,
                  color: color,
                  value: '${dueTasks.length}',
                  label: l10n.tasksDue,
                ),
                _DashboardMetric(
                  icon: Icons.spa_outlined,
                  color: context.sectionColors.habits,
                  value: '${dueHabits.length}',
                  label: l10n.habitsDue,
                ),
              ];
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final metric in metrics)
                    SizedBox(width: width, child: metric),
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          _StartFocusCard(onTap: () => context.go(AppRoutes.focus)),
          const SizedBox(height: 24),
          _SectionHeading(
            title: l10n.tasksDue,
            actionLabel: l10n.tabTasks,
            onAction: () => context.go(AppRoutes.tasks),
          ),
          const SizedBox(height: 8),
          if (dueTasks.isEmpty)
            _InlineEmpty(text: l10n.noTasksToday)
          else
            ...dueTasks.take(3).map(
                  (task) => _HomeTaskRow(
                    task: task,
                    onToggle: () => ref
                        .read(productivityProvider.notifier)
                        .toggleTask(task),
                  ),
                ),
          const SizedBox(height: 24),
          _SectionHeading(
            title: l10n.habitsDue,
            actionLabel: l10n.tabHabits,
            onAction: () => context.go(AppRoutes.habits),
          ),
          const SizedBox(height: 8),
          if (dueHabits.isEmpty)
            _InlineEmpty(text: l10n.noHabitsToday)
          else
            ...dueHabits.take(5).map(
                  (habit) => _HomeHabitRow(
                    habit: habit,
                    onToggle: () => ref
                        .read(productivityProvider.notifier)
                        .toggleHabit(habit, today),
                  ),
                ),
          if (bestHabitStreak > 0) ...[
            const SizedBox(height: 16),
            Card(
              color: context.sectionColors.habits.withValues(alpha: 0.1),
              child: ListTile(
                leading: Icon(
                  Icons.local_fire_department_rounded,
                  color: context.sectionColors.habits,
                ),
                title: Text(l10n.currentStreak),
                trailing: Text(
                  '$bestHabitStreak ${l10n.daysShort}',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: context.sectionColors.habits),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DashboardMetric extends StatelessWidget {
  const _DashboardMetric({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
    this.suffix,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;
  final String? suffix;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 8),
              Text(
                suffix == null ? value : '$value $suffix',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ),
      );
}

class _StartFocusCard extends StatelessWidget {
  const _StartFocusCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = context.sectionColors.focus;
    return Card(
      clipBehavior: Clip.antiAlias,
      color: color,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(18, 16, 14, 16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .onPrimary
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.timer_rounded,
                  color: Theme.of(context).colorScheme.onPrimary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.startFocus,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Theme.of(context).colorScheme.onPrimary,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.l10n.phaseFocus,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onPrimary
                                .withValues(alpha: 0.82),
                          ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .onPrimary
                      .withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  color: Theme.of(context).colorScheme.onPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });
  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          TextButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      );
}

class _InlineEmpty extends StatelessWidget {
  const _InlineEmpty({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(16),
          child: Row(
            children: [
              const Icon(Icons.check_circle_outline_rounded),
              const SizedBox(width: 12),
              Expanded(child: Text(text)),
            ],
          ),
        ),
      );
}

class _HomeTaskRow extends StatelessWidget {
  const _HomeTaskRow({required this.task, required this.onToggle});
  final TaskItem task;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) => Card(
        child: CheckboxListTile(
          value: task.isDone,
          onChanged: (_) => onToggle(),
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(task.title, maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: task.dueAt == null
              ? null
              : Text(
                  DateFormat.Hm(Localizations.localeOf(context).toString())
                      .format(task.dueAt!),
                ),
        ),
      );
}

class _HomeHabitRow extends StatelessWidget {
  const _HomeHabitRow({required this.habit, required this.onToggle});
  final HabitItem habit;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final count = habit.countOn(DateTime.now());
    final complete = count >= habit.targetPerDay;
    return Card(
      child: CheckboxListTile(
        value: complete,
        onChanged: (_) => onToggle(),
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(habit.name),
        subtitle: habit.targetPerDay > 1
            ? Text('$count / ${habit.targetPerDay}')
            : null,
        activeColor: context.sectionColors.habits,
      ),
    );
  }
}

bool _sameDay(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;
