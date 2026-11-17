import 'package:waqti/domain/entities/habit_item.dart';

List<DateTime> dueDatesBetween(HabitItem habit, DateTime from, DateTime to) {
  var cursor = DateTime(from.year, from.month, from.day);
  final end = DateTime(to.year, to.month, to.day);
  if (cursor.isAfter(end)) return const [];

  final dates = <DateTime>[];
  while (!cursor.isAfter(end)) {
    if (habit.occursOn(cursor)) dates.add(cursor);
    cursor = DateTime(cursor.year, cursor.month, cursor.day + 1);
  }
  return dates;
}

int currentStreak(HabitItem habit, DateTime through) {
  if (habit.archivedAt != null &&
      DateTime(through.year, through.month, through.day).isAfter(
        DateTime(
          habit.archivedAt!.year,
          habit.archivedAt!.month,
          habit.archivedAt!.day,
        ),
      )) {
    return 0;
  }
  var cursor = DateTime(through.year, through.month, through.day);
  if (habit.occursOn(cursor) && habit.countOn(cursor) < habit.targetPerDay) {
    cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
  }

  var streak = 0;
  for (var i = 0; i < 36600; i++) {
    if (cursor.isBefore(
      DateTime(
        habit.startDate.year,
        habit.startDate.month,
        habit.startDate.day,
      ),
    )) {
      break;
    }
    if (habit.occursOn(cursor)) {
      if (habit.countOn(cursor) < habit.targetPerDay) break;
      streak++;
    }
    cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
  }
  return streak;
}

int longestStreak(HabitItem habit, DateTime through) {
  final dueDates = dueDatesBetween(habit, habit.startDate, through);
  var current = 0;
  var longest = 0;
  for (final date in dueDates) {
    if (habit.countOn(date) >= habit.targetPerDay) {
      current++;
      if (current > longest) longest = current;
    } else {
      current = 0;
    }
  }
  return longest;
}

double completionRate(HabitItem habit, DateTime from, DateTime to) {
  final dueDates = dueDatesBetween(habit, from, to);
  if (dueDates.isEmpty) return 0;
  final completed = dueDates
      .where((date) => habit.countOn(date) >= habit.targetPerDay)
      .length;
  return completed / dueDates.length;
}

int totalCompletions(HabitItem habit, DateTime from, DateTime to) {
  return dueDatesBetween(
    habit,
    from,
    to,
  ).fold(0, (total, date) => total + habit.countOn(date));
}
