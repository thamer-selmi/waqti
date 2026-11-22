import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:waqti/app/theme/section_colors.dart';
import 'package:waqti/core/utils/l10n_extension.dart';
import 'package:waqti/domain/entities/habit_item.dart';
import 'package:waqti/domain/usecases/habit_statistics.dart';
import 'package:waqti/features/productivity/providers/productivity_provider.dart';

class HabitsScreen extends ConsumerStatefulWidget {
  const HabitsScreen({super.key});

  @override
  ConsumerState<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends ConsumerState<HabitsScreen> {
  bool _showArchived = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(productivityProvider);
    final today = DateTime.now();
    final activeHabits =
        state.habits.where((habit) => habit.archivedAt == null).toList();
    final habits = state.habits
        .where((habit) => (habit.archivedAt != null) == _showArchived)
        .toList()
      ..sort(
        (first, second) =>
            first.name.toLowerCase().compareTo(second.name.toLowerCase()),
      );
    final dueHabits =
        activeHabits.where((habit) => habit.occursOn(today)).toList();
    final completedToday = dueHabits
        .where((habit) => habit.countOn(today) >= habit.targetPerDay)
        .length;
    final todayProgress =
        dueHabits.isEmpty ? 0.0 : completedToday / dueHabits.length;
    final from = DateTime(today.year, today.month, today.day - 29);
    final lastMonthDueOccurrences = [
      for (final habit in activeHabits)
        for (final date in dueDatesBetween(habit, from, today)) (habit, date),
    ];
    final completedThisMonth = lastMonthDueOccurrences
        .where(
          (occurrence) =>
              occurrence.$1.countOn(occurrence.$2) >=
              occurrence.$1.targetPerDay,
        )
        .length;
    final monthlyConsistency = lastMonthDueOccurrences.isEmpty
        ? 0.0
        : completedThisMonth / lastMonthDueOccurrences.length;
    final color = context.sectionColors.habits;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tabHabits),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Theme(
                    data: sectionTheme(context, color),
                    child: SegmentedButton<bool>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(value: false, label: Text(l10n.active)),
                        ButtonSegment(value: true, label: Text(l10n.archived)),
                      ],
                      selected: {_showArchived},
                      onSelectionChanged: (selection) =>
                          setState(() => _showArchived = selection.first),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                _DueCount(value: dueHabits.length, color: color),
              ],
            ),
          ),
          if (!_showArchived && activeHabits.isNotEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 12),
              child: _HabitStatisticsCard(
                dueToday: dueHabits.length,
                completedToday: completedToday,
                todayProgress: todayProgress,
                monthlyConsistency: monthlyConsistency,
              ),
            ),
          Expanded(
            child: habits.isEmpty
                ? _HabitEmptyState(archived: _showArchived)
                : ListView.separated(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      16,
                      0,
                      16,
                      24,
                    ),
                    itemCount: habits.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 8),
                    itemBuilder: (context, index) => _HabitCard(
                      habit: habits[index],
                      onToggle: () => ref
                          .read(productivityProvider.notifier)
                          .toggleHabit(habits[index], today),
                      onEdit: () => _openEditor(context, habit: habits[index]),
                      onArchive: () => _archive(habits[index]),
                      onRestore: () => _restore(habits[index]),
                      onDelete: () => _deleteHabit(habits[index]),
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: _showArchived
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openEditor(context),
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.add),
              backgroundColor: color,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
            ),
    );
  }

  Future<void> _openEditor(BuildContext context, {HabitItem? habit}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => Theme(
        data: sectionTheme(context, context.sectionColors.habits),
        child: HabitEditorSheet(habit: habit),
      ),
    );
  }

  Future<void> _archive(HabitItem habit) async {
    await ref.read(productivityProvider.notifier).archiveHabit(habit);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l10n.habitArchived)));
  }

  Future<void> _restore(HabitItem habit) async {
    await ref
        .read(productivityProvider.notifier)
        .updateHabit(habit.copyWith(clearArchivedAt: true));
  }

  Future<void> _deleteHabit(HabitItem habit) async {
    final l10n = context.l10n;
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteHabitTitle),
        content: Text(l10n.deleteHabitBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton.tonal(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !mounted) return;
    await ref.read(productivityProvider.notifier).deleteHabit(habit.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.habitDeleted)));
  }
}

class _HabitStatisticsCard extends StatelessWidget {
  const _HabitStatisticsCard({
    required this.dueToday,
    required this.completedToday,
    required this.todayProgress,
    required this.monthlyConsistency,
  });

  final int dueToday;
  final int completedToday;
  final double todayProgress;
  final double monthlyConsistency;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final color = context.sectionColors.habits;
    final percent = NumberFormat.percentPattern(
      Localizations.localeOf(context).toString(),
    ).format(monthlyConsistency);

    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.insights_rounded, color: color),
                const SizedBox(width: 8),
                Text(l10n.statistics,
                    style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _HabitStatistic(
                    label: l10n.todayProgress,
                    value: '$completedToday / $dueToday',
                    color: color,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _HabitStatistic(
                    label: l10n.monthlyConsistency,
                    value: percent,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: todayProgress,
                minHeight: 7,
                color: color,
                backgroundColor: color.withValues(alpha: 0.13),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '$completedToday / $dueToday ${l10n.habitsCompleted}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HabitStatistic extends StatelessWidget {
  const _HabitStatistic({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(color: color, fontWeight: FontWeight.w700),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      );
}

class _DueCount extends StatelessWidget {
  const _DueCount({required this.value, required this.color});
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.event_available_rounded, size: 16, color: color),
              const SizedBox(width: 6),
              Text(
                '$value ${context.l10n.habitsDue}',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ),
        ),
      );
}

class _HabitCard extends StatelessWidget {
  const _HabitCard({
    required this.habit,
    required this.onToggle,
    required this.onEdit,
    required this.onArchive,
    required this.onRestore,
    required this.onDelete,
  });

  final HabitItem habit;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onArchive;
  final VoidCallback onRestore;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final today = DateTime.now();
    final due = habit.occursOn(today);
    final count = habit.countOn(today);
    final progress = (count / habit.targetPerDay).clamp(0.0, 1.0).toDouble();
    final color = context.sectionColors.habits;
    final streak = currentStreak(habit, today);
    final bestStreak = longestStreak(habit, today);
    final from = DateTime(today.year, today.month, today.day - 29);
    final rate = NumberFormat.percentPattern(
      Localizations.localeOf(context).toString(),
    ).format(completionRate(habit, from, today));
    final locale = Localizations.localeOf(context).toString();
    final weekdays = habit.weekdays.toList()..sort();
    final monthSchedule = habit.interval == 1
        ? l10n.monthly
        : '${l10n.every} ${habit.interval} ${l10n.months}';
    final frequency = switch (habit.frequency) {
      HabitFrequency.daily => habit.interval == 1
          ? l10n.daily
          : '${l10n.every} ${habit.interval} ${l10n.days}',
      HabitFrequency.weekly => [
          habit.interval == 1
              ? l10n.weekly
              : '${l10n.every} ${habit.interval} ${l10n.weeks}',
          weekdays
              .map(
                (weekday) =>
                    DateFormat.E(locale).format(DateTime(2024, 1, weekday)),
              )
              .join(', '),
        ].where((value) => value.isNotEmpty).join(' · '),
      HabitFrequency.monthly =>
        '$monthSchedule · ${l10n.monthDay}: ${habit.monthDay}',
    };

    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 12),
        child: Row(
          children: [
            SizedBox(
              width: 48,
              height: 48,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 4,
                    color: color,
                    backgroundColor: color.withValues(alpha: 0.13),
                  ),
                  Center(
                    child: Icon(
                      habit.archivedAt == null
                          ? Icons.spa_outlined
                          : Icons.inventory_2_outlined,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: InkWell(
                onTap: onEdit,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(vertical: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        habit.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '$frequency · ${habit.targetPerDay}×',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          _StatusPill(
                            icon: due
                                ? Icons.event_available_rounded
                                : Icons.event_busy_outlined,
                            label: due ? l10n.dueToday : l10n.notDueToday,
                            color: due
                                ? color
                                : Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                          ),
                          if (streak > 0)
                            _StatusPill(
                              icon: Icons.local_fire_department_outlined,
                              label: '$streak ${l10n.daysShort}',
                              color: context.sectionColors.warning,
                            ),
                          _StatusPill(
                            icon: Icons.insights_outlined,
                            label: '$rate ${l10n.completionRate}',
                            color: color,
                          ),
                          if (bestStreak > 0)
                            _StatusPill(
                              icon: Icons.emoji_events_outlined,
                              label:
                                  '${l10n.bestStreak}: $bestStreak ${l10n.daysShort}',
                              color: context.sectionColors.warning,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (habit.archivedAt == null)
              IconButton(
                tooltip: due ? l10n.done : l10n.notDueToday,
                onPressed: due ? onToggle : null,
                icon: Icon(
                  count >= habit.targetPerDay
                      ? Icons.check_circle_rounded
                      : Icons.add_circle_outline_rounded,
                ),
                color: color,
              )
            else
              IconButton(
                tooltip: l10n.active,
                onPressed: onRestore,
                icon: const Icon(Icons.unarchive_outlined),
              ),
            PopupMenuButton<String>(
              tooltip: l10n.habitOptions,
              onSelected: (value) {
                if (value == 'edit') {
                  onEdit();
                } else if (value == 'archive') {
                  onArchive();
                } else {
                  onDelete();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(value: 'edit', child: Text(l10n.edit)),
                if (habit.archivedAt == null)
                  PopupMenuItem(value: 'archive', child: Text(l10n.archived)),
                PopupMenuItem(value: 'delete', child: Text(l10n.delete)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.icon,
    required this.label,
    required this.color,
  });
  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(7, 3, 7, 3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: color),
              ),
            ],
          ),
        ),
      );
}

class _HabitEmptyState extends StatelessWidget {
  const _HabitEmptyState({required this.archived});
  final bool archived;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.spa_outlined,
                size: 56,
                color: context.sectionColors.habits,
              ),
              const SizedBox(height: 16),
              Text(
                archived ? context.l10n.archived : context.l10n.habitEmptyTitle,
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              if (!archived) ...[
                const SizedBox(height: 8),
                Text(context.l10n.habitEmptyBody, textAlign: TextAlign.center),
              ],
            ],
          ),
        ),
      );
}

class HabitEditorSheet extends ConsumerStatefulWidget {
  const HabitEditorSheet({this.habit, super.key});
  final HabitItem? habit;

  @override
  ConsumerState<HabitEditorSheet> createState() => _HabitEditorSheetState();
}

class _HabitEditorSheetState extends ConsumerState<HabitEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _intervalController;
  late final TextEditingController _targetController;
  late HabitFrequency _frequency;
  late Set<int> _weekdays;
  late int _monthDay;

  @override
  void initState() {
    super.initState();
    final habit = widget.habit;
    _nameController = TextEditingController(text: habit?.name ?? '');
    _intervalController = TextEditingController(
      text: '${habit?.interval ?? 1}',
    );
    _targetController = TextEditingController(
      text: '${habit?.targetPerDay ?? 1}',
    );
    _frequency = habit?.frequency ?? HabitFrequency.daily;
    _weekdays = habit?.weekdays.toSet() ?? {DateTime.now().weekday};
    _monthDay = habit?.monthDay ?? DateTime.now().day;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _intervalController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(20, 4, 20, 20 + bottom),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.habit == null ? l10n.add : l10n.edit,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                autofocus: true,
                maxLength: 80,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: l10n.habitName),
                validator: (value) => value == null || value.trim().isEmpty
                    ? l10n.validationRequired
                    : null,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<HabitFrequency>(
                initialValue: _frequency,
                decoration: InputDecoration(labelText: l10n.frequency),
                items: [
                  DropdownMenuItem(
                    value: HabitFrequency.daily,
                    child: Text(l10n.daily),
                  ),
                  DropdownMenuItem(
                    value: HabitFrequency.weekly,
                    child: Text(l10n.weekly),
                  ),
                  DropdownMenuItem(
                    value: HabitFrequency.monthly,
                    child: Text(l10n.monthly),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _frequency = value);
                },
              ),
              const SizedBox(height: 12),
              if (_frequency == HabitFrequency.weekly) ...[
                Text(
                  l10n.weekly,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: [
                    for (var weekday = 1; weekday <= 7; weekday++)
                      FilterChip(
                        label: Text(
                          DateFormat.E(
                            Localizations.localeOf(context).toString(),
                          ).format(DateTime(2024, 1, weekday)),
                        ),
                        selected: _weekdays.contains(weekday),
                        onSelected: (selected) => setState(() {
                          if (selected) {
                            _weekdays.add(weekday);
                          } else if (_weekdays.length > 1) {
                            _weekdays.remove(weekday);
                          }
                        }),
                      ),
                  ],
                ),
              ],
              if (_frequency == HabitFrequency.monthly) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.monthDay,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Slider(
                  value: _monthDay.toDouble(),
                  min: 1,
                  max: 31,
                  divisions: 30,
                  label: '$_monthDay',
                  onChanged: (value) =>
                      setState(() => _monthDay = value.round()),
                ),
                Center(child: Text('$_monthDay')),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _intervalController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l10n.interval),
                      validator: (value) =>
                          _validRange(value, 1, 365, l10n.validationRequired),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _targetController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l10n.targetPerDay),
                      validator: (value) =>
                          _validRange(value, 1, 99, l10n.validationRequired),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(onPressed: _save, child: Text(l10n.save)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _validRange(String? value, int min, int max, String error) {
    final parsed = int.tryParse(value ?? '');
    return parsed == null || parsed < min || parsed > max ? error : null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final notifier = ref.read(productivityProvider.notifier);
    final habit = widget.habit;
    if (habit == null) {
      await notifier.addHabit(
        name: _nameController.text,
        frequency: _frequency,
        interval: int.parse(_intervalController.text),
        targetPerDay: int.parse(_targetController.text),
        weekdays: _weekdays,
        monthDay: _monthDay,
      );
    } else {
      await notifier.updateHabit(
        habit.copyWith(
          name: _nameController.text.trim(),
          frequency: _frequency,
          interval: int.parse(_intervalController.text),
          targetPerDay: int.parse(_targetController.text),
          weekdays: _weekdays,
          monthDay: _monthDay,
        ),
      );
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l10n.habitSaved)));
  }
}
