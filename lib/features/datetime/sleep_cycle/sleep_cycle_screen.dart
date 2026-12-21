import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int sleepCycleMinutes = 90;
const List<int> defaultSleepCycles = [6, 5, 4, 3, 2, 1];

class SleepCycleOption {
  const SleepCycleOption({
    required this.cycles,
    required this.time,
    required this.sleepMinutes,
  });

  final int cycles;
  final DateTime time;
  final int sleepMinutes;

  String get sleepLabel {
    final hours = sleepMinutes / 60;
    return hours == hours.roundToDouble()
        ? '${hours.toInt()}h'
        : '${hours.toStringAsFixed(1)}h';
  }
}

void _validateSleepOptions(List<int> cycles, int fallAsleepMinutes) {
  if (fallAsleepMinutes < 0 || fallAsleepMinutes > 120) {
    throw ArgumentError('Fall-asleep minutes must be between 0 and 120.');
  }
  if (cycles.isEmpty) {
    throw ArgumentError('Choose at least one cycle count.');
  }
  for (final cycle in cycles) {
    if (cycle < 1 || cycle > 12) {
      throw ArgumentError('Cycle counts must be between 1 and 12.');
    }
  }
}

/// Returns recommended bedtimes for waking up at [wakeTime].
List<SleepCycleOption> bedtimesForWakeTime(
  DateTime wakeTime, {
  List<int> cycles = defaultSleepCycles,
  int fallAsleepMinutes = 15,
}) {
  _validateSleepOptions(cycles, fallAsleepMinutes);
  return [
    for (final cycle in cycles)
      SleepCycleOption(
        cycles: cycle,
        time: wakeTime.subtract(
          Duration(minutes: fallAsleepMinutes + cycle * sleepCycleMinutes),
        ),
        sleepMinutes: cycle * sleepCycleMinutes,
      ),
  ];
}

/// Returns recommended wake times when going to bed at [bedtime].
List<SleepCycleOption> wakeTimesForBedtime(
  DateTime bedtime, {
  List<int> cycles = defaultSleepCycles,
  int fallAsleepMinutes = 15,
}) {
  _validateSleepOptions(cycles, fallAsleepMinutes);
  return [
    for (final cycle in cycles)
      SleepCycleOption(
        cycles: cycle,
        time: bedtime.add(
          Duration(minutes: fallAsleepMinutes + cycle * sleepCycleMinutes),
        ),
        sleepMinutes: cycle * sleepCycleMinutes,
      ),
  ];
}

String _formatDate(DateTime value) {
  final year = value.year.toString().padLeft(4, '0');
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

String _formatTime(DateTime value) {
  final hour = value.hour.toString().padLeft(2, '0');
  final minute = value.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

class SleepCycleScreen extends StatefulWidget {
  const SleepCycleScreen({super.key});

  @override
  State<SleepCycleScreen> createState() => _SleepCycleScreenState();
}

class _SleepCycleScreenState extends State<SleepCycleScreen> {
  final _fallAsleepController = TextEditingController(text: '15');
  bool _wakeMode = true;
  late DateTime _dateTime;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _dateTime = today.add(const Duration(hours: 7));
  }

  @override
  void dispose() {
    _fallAsleepController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateTime,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      _dateTime = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _dateTime.hour,
        _dateTime.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dateTime),
    );
    if (picked == null) return;
    setState(() {
      _dateTime = DateTime(
        _dateTime.year,
        _dateTime.month,
        _dateTime.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    List<SleepCycleOption>? options;
    var error = '';
    final fallAsleep = int.tryParse(_fallAsleepController.text.trim());
    if (fallAsleep == null) {
      error = 'Enter valid fall-asleep minutes.';
    } else {
      try {
        options = _wakeMode
            ? bedtimesForWakeTime(_dateTime, fallAsleepMinutes: fallAsleep)
            : wakeTimesForBedtime(_dateTime, fallAsleepMinutes: fallAsleep);
      } on ArgumentError catch (exception) {
        error = '${exception.message}';
      }
    }
    final heading = _wakeMode
        ? 'Recommended bedtimes'
        : 'Recommended wake times';
    final report = options == null
        ? ''
        : [
            heading,
            '${_wakeMode ? 'Wake' : 'Bed'} time: '
                '${_formatDate(_dateTime)} ${_formatTime(_dateTime)}',
            for (final option in options)
              '${option.cycles} cycles (${option.sleepLabel}): '
                  '${_formatDate(option.time)} ${_formatTime(option.time)}',
          ].join('\n');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sleep Cycle Calculator'),
        actions: [
          if (report.isNotEmpty) CopyButton(text: report, label: 'Times'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Find bedtimes based on 90-minute sleep cycles for a chosen '
                  'wake time, or calculate wake times from a bedtime.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<bool>(
                  initialValue: _wakeMode,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Mode',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: true, child: Text('Wake up at')),
                    DropdownMenuItem(value: false, child: Text('Go to bed at')),
                  ],
                  onChanged: (value) =>
                      setState(() => _wakeMode = value ?? true),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    SizedBox(
                      width: 70,
                      child: Text('Date', style: theme.textTheme.labelLarge),
                    ),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickDate,
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(_formatDate(_dateTime)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    SizedBox(
                      width: 70,
                      child: Text('Time', style: theme.textTheme.labelLarge),
                    ),
                    OutlinedButton.icon(
                      onPressed: _pickTime,
                      icon: const Icon(Icons.access_time),
                      label: Text(_formatTime(_dateTime)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _fallAsleepController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Fall asleep (minutes)',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (error.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    error,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.red,
                    ),
                  ),
                ],
                if (options != null) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            heading,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final option in options)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${option.cycles} cycles '
                                      '(${option.sleepLabel} sleep)',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                                  Text(
                                    '${_formatDate(option.time)} '
                                    '${_formatTime(option.time)}',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontFamily: 'monospace',
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          ToolStatusBar(
            info: [
              _wakeMode ? 'Wake time' : 'Bedtime',
              if (options != null)
                '${options.length} options'
              else
                'Invalid input',
            ],
          ),
        ],
      ),
    );
  }
}
