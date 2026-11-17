import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:waqti/app/theme/section_colors.dart';
import 'package:waqti/core/utils/l10n_extension.dart';
import 'package:waqti/domain/entities/focus_data.dart';
import 'package:waqti/features/productivity/providers/productivity_provider.dart';

class FocusScreen extends ConsumerWidget {
  const FocusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(productivityProvider);
    final timer = state.timer;
    final now = DateTime.now();
    final section = context.sectionColors;
    final color = timer.phase == FocusPhase.focus
        ? section.focus
        : Theme.of(context).colorScheme.primary;
    final planned = timer.durationFor(timer.phase);
    final phaseName = switch (timer.phase) {
      FocusPhase.focus => l10n.phaseFocus,
      FocusPhase.shortBreak => l10n.phaseShortBreak,
      FocusPhase.longBreak => l10n.phaseLongBreak,
    };
    final today = DateTime(now.year, now.month, now.day);
    final todaySessions = state.sessions
        .where((session) => _isSameDay(session.endedAt, today))
        .toList();
    final focusMinutes = todaySessions.fold<int>(
      0,
      (total, session) => total + session.durationSeconds ~/ 60,
    );
    final presetLabels =
        FocusTimer.presets.map((preset) => '${preset.$1}').toList();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabFocus)),
      body: Theme(
        data: sectionTheme(context, color),
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 28),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsetsDirectional.all(24),
                child: Column(
                  children: [
                    Text(
                      phaseName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 24),
                    FocusTimerDial(
                      timer: timer,
                      color: color,
                      cycleLabel: '${timer.cycle + 1} / 4',
                    ),
                    const SizedBox(height: 24),
                    Text(
                      l10n.preset,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<int>(
                      showSelectedIcon: false,
                      segments: [
                        for (var index = 0;
                            index < presetLabels.length;
                            index++)
                          ButtonSegment(
                            value: index,
                            label: Text(
                              '${presetLabels[index]} ${l10n.minutesShort}',
                            ),
                          ),
                      ],
                      selected: {timer.presetIndex},
                      onSelectionChanged: timer.isRunning
                          ? null
                          : (value) => ref
                              .read(productivityProvider.notifier)
                              .setPreset(value.first),
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: () => timer.isRunning
                              ? ref
                                  .read(productivityProvider.notifier)
                                  .pauseTimer()
                              : ref
                                  .read(productivityProvider.notifier)
                                  .startTimer(),
                          icon: Icon(
                            timer.isRunning
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                          label: Text(
                            timer.isRunning
                                ? l10n.pause
                                : timer.pausedSeconds < planned
                                    ? l10n.resume
                                    : l10n.start,
                          ),
                          style: FilledButton.styleFrom(backgroundColor: color),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => ref
                              .read(productivityProvider.notifier)
                              .resetTimer(),
                          icon: const Icon(Icons.restart_alt_rounded),
                          label: Text(l10n.reset),
                        ),
                        IconButton.filledTonal(
                          tooltip: l10n.skip,
                          onPressed: () => ref
                              .read(productivityProvider.notifier)
                              .skipTimer(),
                          icon: const Icon(Icons.skip_next_rounded),
                        ),
                      ],
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.autoStart),
                      value: state.autoStartNext,
                      onChanged: (value) => ref
                          .read(productivityProvider.notifier)
                          .setAutoStartNext(value),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.hourglass_bottom_rounded,
                    label: l10n.focusMinutes,
                    value: '$focusMinutes ${l10n.minutesShort}',
                    color: color,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    icon: Icons.check_circle_outline_rounded,
                    label: l10n.sessionsToday,
                    value: '${todaySessions.length}',
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Text(
              l10n.recentSessions,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (todaySessions.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(l10n.noSessionsYet),
                ),
              )
            else
              ...todaySessions.take(8).map(
                    (session) => Card(
                      child: ListTile(
                        contentPadding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 14,
                          vertical: 4,
                        ),
                        leading: CircleAvatar(
                          backgroundColor: color.withValues(alpha: 0.12),
                          foregroundColor: color,
                          child: const Icon(Icons.check_rounded),
                        ),
                        title: Text(
                          '${session.durationSeconds ~/ 60} ${l10n.minutesShort}',
                        ),
                        subtitle: Text(
                          DateFormat.Hm(
                            Localizations.localeOf(context).toString(),
                          ).format(session.endedAt),
                        ),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

class FocusTimerDial extends ConsumerStatefulWidget {
  const FocusTimerDial({
    required this.timer,
    required this.color,
    required this.cycleLabel,
    super.key,
  });

  final FocusTimer timer;
  final Color color;
  final String cycleLabel;

  @override
  ConsumerState<FocusTimerDial> createState() => _FocusTimerDialState();
}

class _FocusTimerDialState extends ConsumerState<FocusTimerDial>
    with WidgetsBindingObserver {
  Timer? _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _syncTicker();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(productivityProvider.notifier).synchronizeTimer();
    });
  }

  @override
  void didUpdateWidget(covariant FocusTimerDial oldWidget) {
    super.didUpdateWidget(oldWidget);
    _now = DateTime.now();
    _syncTicker();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _now = DateTime.now();
      ref.read(productivityProvider.notifier).synchronizeTimer();
      if (mounted) setState(() {});
    }
  }

  void _syncTicker() {
    _ticker?.cancel();
    if (!widget.timer.isRunning) return;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _now = DateTime.now());
      ref.read(productivityProvider.notifier).synchronizeTimer();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final timer = widget.timer;
    final remaining = timer.remainingAt(_now);
    final planned = timer.durationFor(timer.phase);
    final progress = planned == 0
        ? 0.0
        : (1 - remaining / planned).clamp(0.0, 1.0).toDouble();
    return SizedBox(
      width: 244,
      height: 244,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 10,
              strokeCap: StrokeCap.round,
              color: widget.color,
              backgroundColor: widget.color.withValues(alpha: 0.12),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${(remaining ~/ 60).toString().padLeft(2, '0')}:${(remaining % 60).toString().padLeft(2, '0')}',
                style: Theme.of(context).textTheme.displayMedium,
              ),
              const SizedBox(height: 6),
              Text(widget.cycleLabel),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color),
              const SizedBox(height: 12),
              Text(value, style: Theme.of(context).textTheme.titleLarge),
              Text(label, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      );
}

bool _isSameDay(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;
