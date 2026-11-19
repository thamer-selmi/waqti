import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:waqti/core/providers/shared_prefs_provider.dart';
import 'package:waqti/domain/entities/focus_data.dart';
import 'package:waqti/domain/entities/habit_item.dart';
import 'package:waqti/domain/entities/task_item.dart';

const _storageKey = 'waqti.productivity.v1';

class ProductivityState {
  const ProductivityState({
    this.tasks = const [],
    this.habits = const [],
    this.sessions = const [],
    this.timer = const FocusTimer(),
    this.autoStartNext = false,
  });

  final List<TaskItem> tasks;
  final List<HabitItem> habits;
  final List<FocusSession> sessions;
  final FocusTimer timer;
  final bool autoStartNext;

  ProductivityState copyWith({
    List<TaskItem>? tasks,
    List<HabitItem>? habits,
    List<FocusSession>? sessions,
    FocusTimer? timer,
    bool? autoStartNext,
  }) =>
      ProductivityState(
        tasks: tasks ?? this.tasks,
        habits: habits ?? this.habits,
        sessions: sessions ?? this.sessions,
        timer: timer ?? this.timer,
        autoStartNext: autoStartNext ?? this.autoStartNext,
      );

  Map<String, Object?> toJson() => {
        'tasks': tasks.map((item) => item.toJson()).toList(),
        'habits': habits.map((item) => item.toJson()).toList(),
        'sessions': sessions.map((item) => item.toJson()).toList(),
        'timer': timer.toJson(),
        'autoStartNext': autoStartNext,
      };

  factory ProductivityState.fromJson(Map<String, Object?> json) =>
      ProductivityState(
        tasks: ((json['tasks'] as List<Object?>?) ?? const [])
            .map((value) => TaskItem.fromJson(value! as Map<String, Object?>))
            .toList(),
        habits: ((json['habits'] as List<Object?>?) ?? const [])
            .map((value) => HabitItem.fromJson(value! as Map<String, Object?>))
            .toList(),
        sessions: ((json['sessions'] as List<Object?>?) ?? const [])
            .map(
              (value) => FocusSession.fromJson(value! as Map<String, Object?>),
            )
            .toList(),
        timer: json['timer'] is Map<String, Object?>
            ? FocusTimer.fromJson(json['timer']! as Map<String, Object?>)
            : const FocusTimer(),
        autoStartNext: json['autoStartNext'] as bool? ?? false,
      );
}

class ProductivityNotifier extends Notifier<ProductivityState> {
  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  ProductivityState build() {
    final encoded = _prefs.getString(_storageKey);
    if (encoded == null) return const ProductivityState();
    try {
      return ProductivityState.fromJson(
        jsonDecode(encoded) as Map<String, Object?>,
      );
    } on Object {
      return const ProductivityState();
    }
  }

  Future<void> _persist() async {
    await _prefs.setString(_storageKey, jsonEncode(state.toJson()));
  }

  Future<void> addTask({
    required String title,
    required String notes,
    required TaskPriority priority,
    DateTime? dueAt,
  }) async {
    final task = TaskItem(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: title.trim(),
      notes: notes.trim(),
      createdAt: DateTime.now(),
      priority: priority,
      dueAt: dueAt,
    );
    state = state.copyWith(tasks: [task, ...state.tasks]);
    await _persist();
  }

  Future<void> updateTask(TaskItem task) async {
    state = state.copyWith(
      tasks: [
        for (final item in state.tasks)
          if (item.id == task.id) task else item,
      ],
    );
    await _persist();
  }

  Future<void> deleteTask(String id) async {
    state = state.copyWith(
      tasks: state.tasks.where((item) => item.id != id).toList(),
    );
    await _persist();
  }

  Future<void> restoreTask(TaskItem task) async {
    if (state.tasks.any((item) => item.id == task.id)) return;
    state = state.copyWith(tasks: [task, ...state.tasks]);
    await _persist();
  }

  Future<void> toggleTask(TaskItem task) async {
    await updateTask(
      task.copyWith(
        completedAt: task.isDone ? null : DateTime.now(),
        clearCompletedAt: task.isDone,
      ),
    );
  }

  Future<void> addHabit({
    required String name,
    required HabitFrequency frequency,
    required int interval,
    required int targetPerDay,
    required Set<int> weekdays,
    required int monthDay,
  }) async {
    final habit = HabitItem(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name.trim(),
      frequency: frequency,
      interval: interval.clamp(1, 365).toInt(),
      targetPerDay: targetPerDay.clamp(1, 99).toInt(),
      weekdays: weekdays,
      monthDay: monthDay.clamp(1, 31).toInt(),
      startDate: DateTime(
        DateTime.now().year,
        DateTime.now().month,
        DateTime.now().day,
      ),
    );
    state = state.copyWith(habits: [habit, ...state.habits]);
    await _persist();
  }

  Future<void> updateHabit(HabitItem habit) async {
    state = state.copyWith(
      habits: [
        for (final item in state.habits)
          if (item.id == habit.id) habit else item,
      ],
    );
    await _persist();
  }

  Future<void> archiveHabit(HabitItem habit) async {
    await updateHabit(habit.copyWith(archivedAt: DateTime.now()));
  }

  Future<void> deleteHabit(String id) async {
    state = state.copyWith(
      habits: state.habits.where((habit) => habit.id != id).toList(),
    );
    await _persist();
  }

  Future<void> toggleHabit(HabitItem habit, DateTime date) async {
    final count = habit.countOn(date);
    final next = count >= habit.targetPerDay ? 0 : count + 1;
    await updateHabit(habit.withCompletion(date, next));
  }

  Future<void> setAutoStartNext(bool value) async {
    state = state.copyWith(autoStartNext: value);
    await _persist();
  }

  Future<void> setPreset(int index) async {
    final selected = index.clamp(0, 2).toInt();
    final next = FocusTimer(
      presetIndex: selected,
      focusMinutes: FocusTimer.presets[selected].$1,
      shortBreakMinutes: FocusTimer.presets[selected].$2,
      longBreakMinutes: FocusTimer.presets[selected].$3,
      cyclesBeforeLongBreak: state.timer.cyclesBeforeLongBreak,
      pausedSeconds: FocusTimer.presets[selected].$1 * 60,
    );
    state = state.copyWith(timer: next);
    await _persist();
  }

  Future<void> updateTimerSettings({
    required int focusMinutes,
    required int shortBreakMinutes,
    required int longBreakMinutes,
    required int cyclesBeforeLongBreak,
  }) async {
    final timer = state.timer;
    final next = FocusTimer(
      presetIndex: timer.presetIndex,
      isCustom: true,
      focusMinutes: focusMinutes.clamp(1, 180).toInt(),
      shortBreakMinutes: shortBreakMinutes.clamp(1, 60).toInt(),
      longBreakMinutes: longBreakMinutes.clamp(1, 60).toInt(),
      cyclesBeforeLongBreak: cyclesBeforeLongBreak.clamp(1, 12).toInt(),
      pausedSeconds: focusMinutes.clamp(1, 180).toInt() * 60,
    );
    state = state.copyWith(timer: next);
    await _persist();
  }

  Future<void> startTimer() async {
    final now = DateTime.now();
    final seconds = state.timer.pausedSeconds > 0
        ? state.timer.pausedSeconds
        : state.timer.durationFor(state.timer.phase);
    state = state.copyWith(
      timer: state.timer.copyWith(
        isRunning: true,
        pausedSeconds: seconds,
        phaseEndsAt: now.add(Duration(seconds: seconds)),
      ),
    );
    await _persist();
  }

  Future<void> pauseTimer() async {
    final timer = state.timer;
    if (!timer.isRunning) return;
    state = state.copyWith(
      timer: timer.copyWith(
        isRunning: false,
        pausedSeconds: timer.remainingAt(DateTime.now()),
        clearPhaseEndsAt: true,
      ),
    );
    await _persist();
  }

  Future<void> resetTimer() async {
    state = state.copyWith(
      timer: FocusTimer(
        presetIndex: state.timer.presetIndex,
        isCustom: state.timer.isCustom,
        focusMinutes: state.timer.focusMinutes,
        shortBreakMinutes: state.timer.shortBreakMinutes,
        longBreakMinutes: state.timer.longBreakMinutes,
        cyclesBeforeLongBreak: state.timer.cyclesBeforeLongBreak,
        pausedSeconds: state.timer.focusMinutes * 60,
      ),
    );
    await _persist();
  }

  Future<void> skipTimer() async {
    final timer = state.timer;
    final next = _nextTimer(timer);
    state = state.copyWith(timer: next);
    await _persist();
  }

  Future<void> synchronizeTimer() async {
    final timer = state.timer;
    final end = timer.phaseEndsAt;
    if (!timer.isRunning || end == null || end.isAfter(DateTime.now())) return;

    final sessions = [...state.sessions];
    if (timer.phase == FocusPhase.focus) {
      final duration = timer.durationFor(FocusPhase.focus);
      sessions.insert(
        0,
        FocusSession(
          startedAt: end.subtract(Duration(seconds: duration)),
          endedAt: end,
          durationSeconds: duration,
        ),
      );
    }
    var next = _nextTimer(timer);
    if (state.autoStartNext) {
      next = next.copyWith(
        isRunning: true,
        phaseEndsAt: DateTime.now().add(Duration(seconds: next.pausedSeconds)),
      );
    }
    state = state.copyWith(timer: next, sessions: sessions);
    await _persist();
  }

  FocusTimer _nextTimer(FocusTimer timer) {
    FocusPhase nextPhase;
    var cycle = timer.cycle;
    if (timer.phase == FocusPhase.focus) {
      cycle++;
      if (cycle >= timer.cyclesBeforeLongBreak) {
        cycle = 0;
        nextPhase = FocusPhase.longBreak;
      } else {
        nextPhase = FocusPhase.shortBreak;
      }
    } else {
      nextPhase = FocusPhase.focus;
    }
    final next = timer.copyWith(
      phase: nextPhase,
      cycle: cycle,
      isRunning: false,
      pausedSeconds: timer.durationFor(nextPhase),
      clearPhaseEndsAt: true,
    );
    return next;
  }
}

final productivityProvider =
    NotifierProvider<ProductivityNotifier, ProductivityState>(
  ProductivityNotifier.new,
);
