import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class WorkHoursSummary {
  const WorkHoursSummary({
    required this.elapsedMinutes,
    required this.breakMinutes,
    required this.workedMinutes,
    required this.regularMinutes,
    required this.overtimeMinutes,
    required this.hourlyRate,
    required this.overtimeMultiplier,
  });

  final int elapsedMinutes;
  final int breakMinutes;
  final int workedMinutes;
  final int regularMinutes;
  final int overtimeMinutes;
  final double hourlyRate;
  final double overtimeMultiplier;

  double get workedHours => workedMinutes / 60;
  double get regularHours => regularMinutes / 60;
  double get overtimeHours => overtimeMinutes / 60;
  double get regularPay => regularHours * hourlyRate;
  double get overtimePay => overtimeHours * hourlyRate * overtimeMultiplier;
  double get totalPay => regularPay + overtimePay;
}

WorkHoursSummary calculateWorkHours({
  required DateTime start,
  required DateTime end,
  int breakMinutes = 0,
  double hourlyRate = 0,
  double overtimeAfterHours = 8,
  double overtimeMultiplier = 1.5,
}) {
  if (!end.isAfter(start)) {
    throw ArgumentError('End time must be after start time.');
  }
  final elapsedMinutes = end.difference(start).inSeconds ~/ 60;
  if (elapsedMinutes <= 0) {
    throw ArgumentError('End time must be at least one minute after start.');
  }
  if (breakMinutes < 0) {
    throw ArgumentError('Break minutes cannot be negative.');
  }
  if (breakMinutes >= elapsedMinutes) {
    throw ArgumentError('Break time must be less than the total elapsed time.');
  }
  if (!hourlyRate.isFinite || hourlyRate < 0) {
    throw ArgumentError('Hourly rate must be 0 or greater.');
  }
  if (!overtimeAfterHours.isFinite ||
      overtimeAfterHours <= 0 ||
      overtimeAfterHours > 24) {
    throw ArgumentError('Overtime threshold must be between 0 and 24 hours.');
  }
  if (!overtimeMultiplier.isFinite ||
      overtimeMultiplier < 1 ||
      overtimeMultiplier > 5) {
    throw ArgumentError('Overtime multiplier must be between 1 and 5.');
  }
  final workedMinutes = elapsedMinutes - breakMinutes;
  final thresholdMinutes = (overtimeAfterHours * 60).round();
  final regularMinutes = math.min(workedMinutes, thresholdMinutes);
  final overtimeMinutes = workedMinutes - regularMinutes;
  return WorkHoursSummary(
    elapsedMinutes: elapsedMinutes,
    breakMinutes: breakMinutes,
    workedMinutes: workedMinutes,
    regularMinutes: regularMinutes,
    overtimeMinutes: overtimeMinutes,
    hourlyRate: hourlyRate,
    overtimeMultiplier: overtimeMultiplier,
  );
}

String formatWorkDuration(int minutes) {
  final safe = math.max(0, minutes);
  final hours = safe ~/ 60;
  final remainder = safe % 60;
  if (hours > 0 && remainder > 0) return '${hours}h ${remainder}m';
  if (hours > 0) return '${hours}h';
  return '${remainder}m';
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

class WorkHoursScreen extends StatefulWidget {
  const WorkHoursScreen({super.key});

  @override
  State<WorkHoursScreen> createState() => _WorkHoursScreenState();
}

class _WorkHoursScreenState extends State<WorkHoursScreen> {
  final _breakController = TextEditingController(text: '30');
  final _rateController = TextEditingController(text: '25');
  final _overtimeAfterController = TextEditingController(text: '8');
  final _overtimeMultiplierController = TextEditingController(text: '1.5');
  late DateTime _start;
  late DateTime _end;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _start = today.add(const Duration(hours: 9));
    _end = today.add(const Duration(hours: 17));
  }

  @override
  void dispose() {
    _breakController.dispose();
    _rateController.dispose();
    _overtimeAfterController.dispose();
    _overtimeMultiplierController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final current = isStart ? _start : _end;
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _start = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _start.hour,
          _start.minute,
        );
      } else {
        _end = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _end.hour,
          _end.minute,
        );
      }
    });
  }

  Future<void> _pickTime({required bool isStart}) async {
    final current = isStart ? _start : _end;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _start = DateTime(
          _start.year,
          _start.month,
          _start.day,
          picked.hour,
          picked.minute,
        );
      } else {
        _end = DateTime(
          _end.year,
          _end.month,
          _end.day,
          picked.hour,
          picked.minute,
        );
      }
    });
  }

  WorkHoursSummary? _summary() {
    final breakMinutes = int.tryParse(_breakController.text.trim());
    final rateText = _rateController.text.trim();
    final hourlyRate = rateText.isEmpty ? 0.0 : double.tryParse(rateText);
    final overtimeAfter = double.tryParse(_overtimeAfterController.text.trim());
    final multiplier = double.tryParse(
      _overtimeMultiplierController.text.trim(),
    );
    if (breakMinutes == null) {
      _error = 'Enter valid break minutes.';
      return null;
    }
    if (hourlyRate == null) {
      _error = 'Enter a valid hourly rate.';
      return null;
    }
    if (overtimeAfter == null) {
      _error = 'Enter a valid overtime threshold.';
      return null;
    }
    if (multiplier == null) {
      _error = 'Enter a valid overtime multiplier.';
      return null;
    }
    try {
      final result = calculateWorkHours(
        start: _start,
        end: _end,
        breakMinutes: breakMinutes,
        hourlyRate: hourlyRate,
        overtimeAfterHours: overtimeAfter,
        overtimeMultiplier: multiplier,
      );
      _error = '';
      return result;
    } on ArgumentError catch (error) {
      _error = '${error.message}';
      return null;
    }
  }

  String _error = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summary = _summary();
    final report = summary == null
        ? ''
        : [
            'Elapsed: ${formatWorkDuration(summary.elapsedMinutes)}',
            'Break: ${formatWorkDuration(summary.breakMinutes)}',
            'Worked: ${formatWorkDuration(summary.workedMinutes)} '
                '(${summary.workedHours.toStringAsFixed(2)} h)',
            'Regular: ${summary.regularHours.toStringAsFixed(2)} h',
            'Overtime: ${summary.overtimeHours.toStringAsFixed(2)} h',
            if (summary.hourlyRate > 0)
              'Estimated pay: \$${summary.totalPay.toStringAsFixed(2)}',
          ].join('\n');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Work Hours Calculator'),
        actions: [
          if (report.isNotEmpty) CopyButton(text: report, label: 'Summary'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Calculate worked duration after breaks, split regular and '
                  'overtime hours, and estimate pay for a shift.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    SizedBox(
                      width: 52,
                      child: Text('Start', style: theme.textTheme.labelLarge),
                    ),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickDate(isStart: true),
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(_formatDate(_start)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () => _pickTime(isStart: true),
                      child: Text(_formatTime(_start)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    SizedBox(
                      width: 52,
                      child: Text('End', style: theme.textTheme.labelLarge),
                    ),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickDate(isStart: false),
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(_formatDate(_end)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () => _pickTime(isStart: false),
                      child: Text(_formatTime(_end)),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _breakController,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Break (minutes)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _rateController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Hourly rate',
                          prefixText: '\$ ',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _overtimeAfterController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Overtime after (hours)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _overtimeMultiplierController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Overtime multiplier',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_error.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.red,
                    ),
                  ),
                ],
                if (summary != null) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Work hours summary',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _WorkHoursRow(
                            label: 'Elapsed time',
                            value: formatWorkDuration(summary.elapsedMinutes),
                          ),
                          _WorkHoursRow(
                            label: 'Break time',
                            value: formatWorkDuration(summary.breakMinutes),
                          ),
                          _WorkHoursRow(
                            label: 'Worked time',
                            value:
                                '${formatWorkDuration(summary.workedMinutes)} '
                                '(${summary.workedHours.toStringAsFixed(2)} h)',
                          ),
                          _WorkHoursRow(
                            label: 'Regular hours',
                            value:
                                '${summary.regularHours.toStringAsFixed(2)} h',
                          ),
                          _WorkHoursRow(
                            label: 'Overtime hours',
                            value:
                                '${summary.overtimeHours.toStringAsFixed(2)} h',
                          ),
                          if (summary.hourlyRate > 0) ...[
                            _WorkHoursRow(
                              label: 'Regular pay',
                              value:
                                  '\$${summary.regularPay.toStringAsFixed(2)}',
                            ),
                            _WorkHoursRow(
                              label: 'Overtime pay',
                              value:
                                  '\$${summary.overtimePay.toStringAsFixed(2)}',
                            ),
                            _WorkHoursRow(
                              label: 'Estimated pay',
                              value: '\$${summary.totalPay.toStringAsFixed(2)}',
                            ),
                          ],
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
              summary == null
                  ? 'Invalid input'
                  : '${summary.workedHours.toStringAsFixed(2)} h worked',
              if (summary != null && summary.hourlyRate > 0)
                '\$${summary.totalPay.toStringAsFixed(2)} estimated',
            ],
          ),
        ],
      ),
    );
  }
}

class _WorkHoursRow extends StatelessWidget {
  const _WorkHoursRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(value, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
