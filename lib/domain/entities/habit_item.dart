enum HabitFrequency { daily, weekly, monthly }

class HabitItem {
  const HabitItem({
    required this.id,
    required this.name,
    required this.frequency,
    required this.interval,
    required this.startDate,
    required this.targetPerDay,
    this.weekdays = const {},
    this.monthDay = 1,
    this.archivedAt,
    this.completions = const {},
  });

  final String id;
  final String name;
  final HabitFrequency frequency;
  final int interval;
  final DateTime startDate;
  final int targetPerDay;
  final Set<int> weekdays;
  final int monthDay;
  final DateTime? archivedAt;
  final Map<String, int> completions;

  int countOn(DateTime date) => completions[dateKey(date)] ?? 0;

  bool occursOn(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    if (day.isBefore(start) ||
        (archivedAt != null &&
            day.isAfter(
              DateTime(archivedAt!.year, archivedAt!.month, archivedAt!.day),
            ))) {
      return false;
    }

    switch (frequency) {
      case HabitFrequency.daily:
        return (_dateOrdinal(day) - _dateOrdinal(start)) % interval == 0;
      case HabitFrequency.weekly:
        final startMonday = DateTime.utc(
          start.year,
          start.month,
          start.day - start.weekday + 1,
        );
        final dateMonday = DateTime.utc(
          day.year,
          day.month,
          day.day - day.weekday + 1,
        );
        final weeks = dateMonday.difference(startMonday).inDays ~/ 7;
        return weeks % interval == 0 && weekdays.contains(day.weekday);
      case HabitFrequency.monthly:
        final months = (day.year - start.year) * 12 + day.month - start.month;
        final effectiveDay = monthDay > DateTime(day.year, day.month + 1, 0).day
            ? DateTime(day.year, day.month + 1, 0).day
            : monthDay;
        return months >= 0 && months % interval == 0 && day.day == effectiveDay;
    }
  }

  HabitItem withCompletion(DateTime date, int count) {
    final next = Map<String, int>.from(completions);
    final key = dateKey(date);
    if (count <= 0) {
      next.remove(key);
    } else {
      next[key] = count;
    }
    return copyWith(completions: next);
  }

  HabitItem copyWith({
    String? name,
    HabitFrequency? frequency,
    int? interval,
    DateTime? startDate,
    int? targetPerDay,
    Set<int>? weekdays,
    int? monthDay,
    DateTime? archivedAt,
    bool clearArchivedAt = false,
    Map<String, int>? completions,
  }) => HabitItem(
    id: id,
    name: name ?? this.name,
    frequency: frequency ?? this.frequency,
    interval: interval ?? this.interval,
    startDate: startDate ?? this.startDate,
    targetPerDay: targetPerDay ?? this.targetPerDay,
    weekdays: weekdays ?? this.weekdays,
    monthDay: monthDay ?? this.monthDay,
    archivedAt: clearArchivedAt ? null : archivedAt ?? this.archivedAt,
    completions: completions ?? this.completions,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'frequency': frequency.name,
    'interval': interval,
    'startDate': dateKey(startDate),
    'targetPerDay': targetPerDay,
    'weekdays': weekdays.toList()..sort(),
    'monthDay': monthDay,
    'archivedAt': archivedAt?.toIso8601String(),
    'completions': completions,
  };

  factory HabitItem.fromJson(Map<String, Object?> json) => HabitItem(
    id: json['id']! as String,
    name: json['name']! as String,
    frequency: HabitFrequency.values.firstWhere(
      (value) => value.name == json['frequency'],
      orElse: () => HabitFrequency.daily,
    ),
    interval: (json['interval'] as num?)?.toInt().clamp(1, 365).toInt() ?? 1,
    startDate: DateTime.parse(json['startDate']! as String),
    targetPerDay:
        (json['targetPerDay'] as num?)?.toInt().clamp(1, 99).toInt() ?? 1,
    weekdays: ((json['weekdays'] as List<Object?>?) ?? const [])
        .map((value) => (value! as num).toInt())
        .where((value) => value >= 1 && value <= 7)
        .toSet(),
    monthDay: (json['monthDay'] as num?)?.toInt().clamp(1, 31).toInt() ?? 1,
    archivedAt: json['archivedAt'] == null
        ? null
        : DateTime.parse(json['archivedAt']! as String),
    completions: ((json['completions'] as Map<Object?, Object?>?) ?? const {})
        .map((key, value) => MapEntry(key! as String, (value! as num).toInt())),
  );
}

int _dateOrdinal(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
    const Duration(days: 1).inMilliseconds;

String dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
