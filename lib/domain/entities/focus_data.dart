enum FocusPhase { focus, shortBreak, longBreak }

class FocusTimer {
  const FocusTimer({
    this.phase = FocusPhase.focus,
    this.presetIndex = 0,
    this.cycle = 0,
    this.isRunning = false,
    this.phaseEndsAt,
    this.pausedSeconds = 25 * 60,
  });

  static const presets = <(int, int, int)>[
    (25, 5, 15),
    (50, 10, 30),
    (90, 20, 30),
  ];

  final FocusPhase phase;
  final int presetIndex;
  final int cycle;
  final bool isRunning;
  final DateTime? phaseEndsAt;
  final int pausedSeconds;

  int durationFor(FocusPhase value) {
    final preset = presets[presetIndex.clamp(0, presets.length - 1).toInt()];
    return switch (value) {
      FocusPhase.focus => preset.$1 * 60,
      FocusPhase.shortBreak => preset.$2 * 60,
      FocusPhase.longBreak => preset.$3 * 60,
    };
  }

  int remainingAt(DateTime now) {
    if (!isRunning || phaseEndsAt == null) return pausedSeconds;
    return phaseEndsAt!
        .difference(now)
        .inSeconds
        .clamp(0, durationFor(phase))
        .toInt();
  }

  FocusTimer copyWith({
    FocusPhase? phase,
    int? presetIndex,
    int? cycle,
    bool? isRunning,
    DateTime? phaseEndsAt,
    bool clearPhaseEndsAt = false,
    int? pausedSeconds,
  }) => FocusTimer(
    phase: phase ?? this.phase,
    presetIndex: presetIndex ?? this.presetIndex,
    cycle: cycle ?? this.cycle,
    isRunning: isRunning ?? this.isRunning,
    phaseEndsAt: clearPhaseEndsAt ? null : phaseEndsAt ?? this.phaseEndsAt,
    pausedSeconds: pausedSeconds ?? this.pausedSeconds,
  );

  Map<String, Object?> toJson() => {
    'phase': phase.name,
    'presetIndex': presetIndex,
    'cycle': cycle,
    'isRunning': isRunning,
    'phaseEndsAt': phaseEndsAt?.toUtc().toIso8601String(),
    'pausedSeconds': pausedSeconds,
  };

  factory FocusTimer.fromJson(Map<String, Object?> json) {
    final timer = FocusTimer(
      phase: FocusPhase.values.firstWhere(
        (value) => value.name == json['phase'],
        orElse: () => FocusPhase.focus,
      ),
      presetIndex:
          (json['presetIndex'] as num?)?.toInt().clamp(0, 2).toInt() ?? 0,
      cycle: (json['cycle'] as num?)?.toInt().clamp(0, 4).toInt() ?? 0,
      isRunning: json['isRunning'] as bool? ?? false,
      phaseEndsAt: json['phaseEndsAt'] == null
          ? null
          : DateTime.parse(json['phaseEndsAt']! as String).toLocal(),
      pausedSeconds: (json['pausedSeconds'] as num?)?.toInt() ?? 25 * 60,
    );
    if (timer.isRunning && timer.phaseEndsAt == null) {
      return timer.copyWith(isRunning: false, clearPhaseEndsAt: true);
    }
    return timer;
  }
}

class FocusSession {
  const FocusSession({
    required this.startedAt,
    required this.endedAt,
    required this.durationSeconds,
  });

  final DateTime startedAt;
  final DateTime endedAt;
  final int durationSeconds;

  Map<String, Object?> toJson() => {
    'startedAt': startedAt.toUtc().toIso8601String(),
    'endedAt': endedAt.toUtc().toIso8601String(),
    'durationSeconds': durationSeconds,
  };

  factory FocusSession.fromJson(Map<String, Object?> json) => FocusSession(
    startedAt: DateTime.parse(json['startedAt']! as String).toLocal(),
    endedAt: DateTime.parse(json['endedAt']! as String).toLocal(),
    durationSeconds: (json['durationSeconds']! as num).toInt(),
  );
}
