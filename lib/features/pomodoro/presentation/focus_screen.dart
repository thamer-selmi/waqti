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
                      cycleLabel:
                          '${timer.cycle + 1} / ${timer.cyclesBeforeLongBreak}',
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.preset,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.timerSettings,
                          onPressed: () => showDialog<void>(
                            context: context,
                            builder: (context) => _TimerSettingsDialog(
                              timer: timer,
                            ),
                          ),
                          icon: const Icon(Icons.tune_rounded),
                        ),
                      ],
                    ),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (var index = 0;
                            index < FocusTimer.presets.length;
                            index++)
                          ChoiceChip(
                            label: Text(
                              '${FocusTimer.presets[index].$1} ${l10n.minutesShort}',
                            ),
                            selected:
                                !timer.isCustom && timer.presetIndex == index,
                            onSelected: timer.isRunning
                                ? null
                                : (_) => ref
                                    .read(productivityProvider.notifier)
                                    .setPreset(index),
                          ),
                        ChoiceChip(
                          label: Text(l10n.custom),
                          selected: timer.isCustom,
                          onSelected: (_) => showDialog<void>(
                            context: context,
                            builder: (context) => _TimerSettingsDialog(
                              timer: timer,
                            ),
                          ),
                        ),
                      ],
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

class _TimerSettingsDialog extends ConsumerStatefulWidget {
  const _TimerSettingsDialog({required this.timer});

  final FocusTimer timer;

  @override
  ConsumerState<_TimerSettingsDialog> createState() =>
      _TimerSettingsDialogState();
}

class _TimerSettingsDialogState extends ConsumerState<_TimerSettingsDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _focusController;
  late final TextEditingController _shortBreakController;
  late final TextEditingController _longBreakController;
  late final TextEditingController _cyclesController;

  @override
  void initState() {
    super.initState();
    _focusController = TextEditingController(
      text: '${widget.timer.focusMinutes}',
    );
    _shortBreakController = TextEditingController(
      text: '${widget.timer.shortBreakMinutes}',
    );
    _longBreakController = TextEditingController(
      text: '${widget.timer.longBreakMinutes}',
    );
    _cyclesController = TextEditingController(
      text: '${widget.timer.cyclesBeforeLongBreak}',
    );
  }

  @override
  void dispose() {
    _focusController.dispose();
    _shortBreakController.dispose();
    _longBreakController.dispose();
    _cyclesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.timerSettings),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.timerSettingsHint,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 16),
              _durationField(
                controller: _focusController,
                label: l10n.focusDuration,
                max: 180,
                suffix: l10n.minutesShort,
              ),
              const SizedBox(height: 10),
              _durationField(
                controller: _shortBreakController,
                label: l10n.phaseShortBreak,
                max: 60,
                suffix: l10n.minutesShort,
              ),
              const SizedBox(height: 10),
              _durationField(
                controller: _longBreakController,
                label: l10n.phaseLongBreak,
                max: 60,
                suffix: l10n.minutesShort,
              ),
              const SizedBox(height: 10),
              _durationField(
                controller: _cyclesController,
                label: l10n.cyclesBeforeLongBreak,
                max: 12,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.save)),
      ],
    );
  }

  Widget _durationField({
    required TextEditingController controller,
    required String label,
    required int max,
    String? suffix,
  }) =>
      TextFormField(
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: label, suffixText: suffix),
        validator: (value) {
          final number = int.tryParse(value ?? '');
          if (number == null || number < 1 || number > max) {
            return context.l10n.timerRangeError;
          }
          return null;
        },
      );

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await ref.read(productivityProvider.notifier).updateTimerSettings(
          focusMinutes: int.parse(_focusController.text),
          shortBreakMinutes: int.parse(_shortBreakController.text),
          longBreakMinutes: int.parse(_longBreakController.text),
          cyclesBeforeLongBreak: int.parse(_cyclesController.text),
        );
    if (mounted) Navigator.of(context).pop();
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
