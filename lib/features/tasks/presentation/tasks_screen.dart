import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:waqti/app/theme/section_colors.dart';
import 'package:waqti/core/utils/l10n_extension.dart';
import 'package:waqti/domain/entities/task_item.dart';
import 'package:waqti/features/productivity/providers/productivity_provider.dart';
import 'package:waqti/l10n/app_localizations.dart';

enum _TaskFilter { today, upcoming, all, completed }

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  _TaskFilter _filter = _TaskFilter.today;
  TaskPriority? _priorityFilter;
  bool _showCalendar = false;
  DateTime _selectedDate = DateTime.now();
  DateTime _visibleMonth = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(productivityProvider);
    final today = DateTime.now();
    final all = [...state.tasks]..sort(_compareTasks);
    final filtered = all.where((task) {
      final matchesTime = switch (_filter) {
        _TaskFilter.today => !task.isDone &&
            task.dueAt != null &&
            !_dateOnly(task.dueAt!).isAfter(_dateOnly(today)),
        _TaskFilter.upcoming => !task.isDone &&
            task.dueAt != null &&
            _dateOnly(task.dueAt!).isAfter(_dateOnly(today)),
        _TaskFilter.all => !task.isDone,
        _TaskFilter.completed => task.isDone,
      };
      return matchesTime &&
          (_priorityFilter == null || task.priority == _priorityFilter);
    }).toList();
    final priorityFiltered = all
        .where(
          (task) => _priorityFilter == null || task.priority == _priorityFilter,
        )
        .toList();
    final color = context.sectionColors.tasks;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tabTasks),
        actions: [
          IconButton(
            tooltip: l10n.calendar,
            onPressed: () => setState(() {
              _showCalendar = !_showCalendar;
              _selectedDate = DateTime.now();
              _visibleMonth = DateTime(
                DateTime.now().year,
                DateTime.now().month,
              );
            }),
            icon: Icon(
              _showCalendar
                  ? Icons.view_list_rounded
                  : Icons.calendar_month_rounded,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          if (!_showCalendar)
            SizedBox(
              height: 58,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 16, 10),
                children: [
                  _filterChip(_TaskFilter.today, l10n.filterToday),
                  _filterChip(_TaskFilter.upcoming, l10n.filterUpcoming),
                  _filterChip(_TaskFilter.all, l10n.filterAll),
                  _filterChip(_TaskFilter.completed, l10n.filterCompleted),
                ],
              ),
            ),
          SizedBox(
            height: 54,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsetsDirectional.fromSTEB(16, 2, 16, 8),
              children: [
                Center(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: Text(
                      l10n.priority,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                ),
                _priorityChip(null, l10n.filterPriorityAll),
                _priorityChip(TaskPriority.low, l10n.priorityLow),
                _priorityChip(TaskPriority.medium, l10n.priorityMedium),
                _priorityChip(TaskPriority.high, l10n.priorityHigh),
              ],
            ),
          ),
          Expanded(
            child: _showCalendar
                ? _CalendarAgenda(
                    tasks: priorityFiltered,
                    selectedDate: _selectedDate,
                    visibleMonth: _visibleMonth,
                    onSelectDate: (date) =>
                        setState(() => _selectedDate = date),
                    onSelectMonth: (month) =>
                        setState(() => _visibleMonth = month),
                    onToday: () => setState(() {
                      _selectedDate = DateTime.now();
                      _visibleMonth = DateTime(
                        DateTime.now().year,
                        DateTime.now().month,
                      );
                    }),
                    onToggleTask: (task) => ref
                        .read(productivityProvider.notifier)
                        .toggleTask(task),
                    onEditTask: (task) => _openEditor(context, task: task),
                  )
                : filtered.isEmpty
                    ? const _TaskEmptyState()
                    : ListView.separated(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          16,
                          4,
                          16,
                          24,
                        ),
                        itemCount: filtered.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final task = filtered[index];
                          return Dismissible(
                            key: ValueKey(task.id),
                            direction: DismissDirection.horizontal,
                            background: _SwipeBackground(
                              color: context.sectionColors.habits,
                              icon: Icons.check_rounded,
                              alignment: AlignmentDirectional.centerStart,
                            ),
                            secondaryBackground: _SwipeBackground(
                              color: Theme.of(context).colorScheme.error,
                              icon: Icons.delete_outline_rounded,
                              alignment: AlignmentDirectional.centerEnd,
                            ),
                            confirmDismiss: (direction) async {
                              if (direction == DismissDirection.startToEnd) {
                                await ref
                                    .read(productivityProvider.notifier)
                                    .toggleTask(task);
                                return false;
                              }
                              return true;
                            },
                            onDismissed: (_) async {
                              await ref
                                  .read(productivityProvider.notifier)
                                  .deleteTask(task.id);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text(l10n.taskDeleted),
                                    action: SnackBarAction(
                                      label: l10n.undo,
                                      onPressed: () => ref
                                          .read(productivityProvider.notifier)
                                          .restoreTask(task),
                                    ),
                                  ),
                                );
                            },
                            child: _TaskCard(
                              task: task,
                              color: color,
                              onToggle: () => ref
                                  .read(productivityProvider.notifier)
                                  .toggleTask(task),
                              onEdit: () => _openEditor(context, task: task),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context),
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.add),
        backgroundColor: color,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
      ),
    );
  }

  Widget _filterChip(_TaskFilter filter, String label) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: _filter == filter,
          onSelected: (_) => setState(() => _filter = filter),
        ),
      );

  Widget _priorityChip(TaskPriority? priority, String label) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: _priorityFilter == priority,
          onSelected: (_) => setState(() => _priorityFilter = priority),
        ),
      );

  Future<void> _openEditor(BuildContext context, {TaskItem? task}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => TaskEditorSheet(task: task),
    );
  }

  int _compareTasks(TaskItem first, TaskItem second) {
    if (first.isDone != second.isDone) return first.isDone ? 1 : -1;
    if (first.dueAt == null && second.dueAt != null) return 1;
    if (first.dueAt != null && second.dueAt == null) return -1;
    final byDate = first.dueAt?.compareTo(second.dueAt ?? first.dueAt!) ?? 0;
    if (byDate != 0) return byDate;
    return second.priority.index.compareTo(first.priority.index);
  }
}

class _CalendarAgenda extends StatelessWidget {
  const _CalendarAgenda({
    required this.tasks,
    required this.selectedDate,
    required this.visibleMonth,
    required this.onSelectDate,
    required this.onSelectMonth,
    required this.onToday,
    required this.onToggleTask,
    required this.onEditTask,
  });

  final List<TaskItem> tasks;
  final DateTime selectedDate;
  final DateTime visibleMonth;
  final ValueChanged<DateTime> onSelectDate;
  final ValueChanged<DateTime> onSelectMonth;
  final VoidCallback onToday;
  final ValueChanged<TaskItem> onToggleTask;
  final ValueChanged<TaskItem> onEditTask;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final l10n = context.l10n;
    final firstDay = DateTime(visibleMonth.year, visibleMonth.month, 1);
    final offset = firstDay.weekday - 1;
    final daysInMonth = DateTime(
      visibleMonth.year,
      visibleMonth.month + 1,
      0,
    ).day;
    final selectedTasks = tasks
        .where(
          (task) => task.dueAt != null && _sameDay(task.dueAt!, selectedDate),
        )
        .toList()
      ..sort(
        (first, second) =>
            second.priority.index.compareTo(first.priority.index),
      );
    final accent = context.sectionColors.tasks;

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsetsDirectional.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: DateFormat.yMMMM(locale).format(
                        DateTime(visibleMonth.year, visibleMonth.month - 1),
                      ),
                      onPressed: () => onSelectMonth(
                        DateTime(visibleMonth.year, visibleMonth.month - 1),
                      ),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Text(
                        DateFormat.yMMMM(locale).format(visibleMonth),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.today,
                      onPressed: onToday,
                      icon: const Icon(Icons.today_outlined),
                    ),
                    IconButton(
                      tooltip: DateFormat.yMMMM(locale).format(
                        DateTime(visibleMonth.year, visibleMonth.month + 1),
                      ),
                      onPressed: () => onSelectMonth(
                        DateTime(visibleMonth.year, visibleMonth.month + 1),
                      ),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
                Row(
                  children: [
                    for (var weekday = 1; weekday <= 7; weekday++)
                      Expanded(
                        child: Center(
                          child: Text(
                            DateFormat.E(locale)
                                .format(DateTime(2024, 1, weekday)),
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: 42,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisExtent: 42,
                  ),
                  itemBuilder: (context, index) {
                    final dayNumber = index - offset + 1;
                    if (dayNumber < 1 || dayNumber > daysInMonth) {
                      return const SizedBox.shrink();
                    }
                    final day = DateTime(
                      visibleMonth.year,
                      visibleMonth.month,
                      dayNumber,
                    );
                    final dayTasks = tasks
                        .where(
                          (task) =>
                              task.dueAt != null && _sameDay(task.dueAt!, day),
                        )
                        .take(3)
                        .toList();
                    final isSelected = _sameDay(day, selectedDate);
                    final isToday = _sameDay(day, DateTime.now());
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => onSelectDate(day),
                      child: Container(
                        margin: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? accent.withValues(alpha: 0.16)
                              : null,
                          borderRadius: BorderRadius.circular(12),
                          border: isToday && !isSelected
                              ? Border.all(color: accent)
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$dayNumber',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    fontWeight:
                                        isSelected ? FontWeight.bold : null,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (final task in dayTasks)
                                  Container(
                                    width: 5,
                                    height: 5,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _priorityColor(
                                        context,
                                        task.priority,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          DateFormat.yMMMMEEEEd(locale).format(selectedDate),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (selectedTasks.isEmpty)
          _InlineCalendarEmpty(text: l10n.noTasksToday)
        else
          ...selectedTasks.map(
            (task) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _TaskCard(
                task: task,
                color: accent,
                onToggle: () => onToggleTask(task),
                onEdit: () => onEditTask(task),
              ),
            ),
          ),
      ],
    );
  }
}

class _InlineCalendarEmpty extends StatelessWidget {
  const _InlineCalendarEmpty({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(16),
          child: Text(text),
        ),
      );
}

bool _sameDay(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;

Color _priorityColor(BuildContext context, TaskPriority priority) =>
    switch (priority) {
      TaskPriority.low => context.sectionColors.habits,
      TaskPriority.medium => context.sectionColors.warning,
      TaskPriority.high => Theme.of(context).colorScheme.error,
    };

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.color,
    required this.onToggle,
    required this.onEdit,
  });

  final TaskItem task;
  final Color color;
  final VoidCallback onToggle;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final now = DateTime.now();
    final isOverdue = !task.isDone &&
        task.dueAt != null &&
        _dateOnly(task.dueAt!).isBefore(_dateOnly(now));
    final priorityColor = switch (task.priority) {
      TaskPriority.low => context.sectionColors.habits,
      TaskPriority.medium => context.sectionColors.warning,
      TaskPriority.high => Theme.of(context).colorScheme.error,
    };
    final priorityName = switch (task.priority) {
      TaskPriority.low => l10n.priorityLow,
      TaskPriority.medium => l10n.priorityMedium,
      TaskPriority.high => l10n.priorityHigh,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 8, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(value: task.isDone, onChanged: (_) => onToggle()),
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: onEdit,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(4, 8, 4, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  decoration: task.isDone
                                      ? TextDecoration.lineThrough
                                      : null,
                                  color: task.isDone
                                      ? Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant
                                      : null,
                                ),
                      ),
                      if (task.notes.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          task.notes,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _TaskBadge(
                            icon: Icons.flag_outlined,
                            label: priorityName,
                            color: priorityColor,
                          ),
                          if (task.dueAt != null)
                            _TaskBadge(
                              icon: Icons.calendar_today_outlined,
                              label: DateFormat.yMMMd(
                                Localizations.localeOf(context).toString(),
                              ).format(task.dueAt!),
                              color: isOverdue
                                  ? Theme.of(context).colorScheme.error
                                  : color,
                            ),
                          if (isOverdue)
                            _TaskBadge(
                              icon: Icons.schedule_rounded,
                              label: l10n.overdue,
                              color: Theme.of(context).colorScheme.error,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: l10n.edit,
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
            ),
          ],
        ),
      ),
    );
  }
}

class _TaskBadge extends StatelessWidget {
  const _TaskBadge({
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
          borderRadius: BorderRadius.circular(24),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 8, 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: color),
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

class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({
    required this.color,
    required this.icon,
    required this.alignment,
  });
  final Color color;
  final IconData icon;
  final AlignmentDirectional alignment;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: alignment,
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 24),
        child: Icon(icon, color: Theme.of(context).colorScheme.onPrimary),
      );
}

class _TaskEmptyState extends StatelessWidget {
  const _TaskEmptyState();
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.inbox_outlined,
                size: 56,
                color: context.sectionColors.tasks,
              ),
              const SizedBox(height: 16),
              Text(
                context.l10n.taskEmptyTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(context.l10n.taskEmptyBody, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}

class TaskEditorSheet extends ConsumerStatefulWidget {
  const TaskEditorSheet({this.task, super.key});
  final TaskItem? task;

  @override
  ConsumerState<TaskEditorSheet> createState() => _TaskEditorSheetState();
}

class _TaskEditorSheetState extends ConsumerState<TaskEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  late TaskPriority _priority;
  DateTime? _dueAt;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task?.title ?? '');
    _notesController = TextEditingController(text: widget.task?.notes ?? '');
    _priority = widget.task?.priority ?? TaskPriority.medium;
    _dueAt = widget.task?.dueAt;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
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
                widget.task == null ? l10n.add : l10n.edit,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleController,
                autofocus: true,
                maxLength: 120,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: l10n.taskTitle),
                validator: (value) => value == null || value.trim().isEmpty
                    ? l10n.validationRequired
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _notesController,
                maxLength: 1000,
                minLines: 2,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: l10n.taskNotes),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.priority,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final priority in TaskPriority.values)
                    ChoiceChip(
                      label: Text(_priorityLabel(priority, l10n)),
                      selected: _priority == priority,
                      onSelected: (_) => setState(() => _priority = priority),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today_outlined),
                title: Text(
                  _dueAt == null
                      ? l10n.dueDateNone
                      : DateFormat.yMMMd(
                          Localizations.localeOf(context).toString(),
                        ).format(_dueAt!),
                ),
                subtitle: Text(l10n.dueDate),
                trailing: _dueAt == null
                    ? const Icon(Icons.add_rounded)
                    : IconButton(
                        tooltip: l10n.clearDate,
                        onPressed: () => setState(() => _dueAt = null),
                        icon: const Icon(Icons.close_rounded),
                      ),
                onTap: _selectDate,
              ),
              const SizedBox(height: 12),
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

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _dueAt ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10),
      helpText: context.l10n.chooseDate,
    );
    if (selected != null && mounted) setState(() => _dueAt = selected);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final notifier = ref.read(productivityProvider.notifier);
    final task = widget.task;
    if (task == null) {
      await notifier.addTask(
        title: _titleController.text,
        notes: _notesController.text,
        priority: _priority,
        dueAt: _dueAt,
      );
    } else {
      await notifier.updateTask(
        task.copyWith(
          title: _titleController.text.trim(),
          notes: _notesController.text.trim(),
          priority: _priority,
          dueAt: _dueAt,
          clearDueAt: _dueAt == null,
        ),
      );
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l10n.taskSaved)));
  }
}

String _priorityLabel(TaskPriority priority, AppLocalizations l10n) =>
    switch (priority) {
      TaskPriority.low => l10n.priorityLow,
      TaskPriority.medium => l10n.priorityMedium,
      TaskPriority.high => l10n.priorityHigh,
    };

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);
