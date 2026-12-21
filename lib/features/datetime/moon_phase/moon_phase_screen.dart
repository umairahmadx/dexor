import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const synodicMonthDays = 29.530588853;
final DateTime _referenceNewMoon = DateTime.utc(2000, 1, 6, 18, 14);

class MoonPhaseInfo {
  const MoonPhaseInfo({
    required this.phaseFraction,
    required this.ageDays,
    required this.illuminationPercent,
    required this.phaseName,
    required this.waxing,
    required this.daysUntilNewMoon,
    required this.daysUntilFullMoon,
    required this.nextNewMoon,
    required this.nextFullMoon,
  });

  final double phaseFraction;
  final double ageDays;
  final double illuminationPercent;
  final String phaseName;
  final bool waxing;
  final double daysUntilNewMoon;
  final double daysUntilFullMoon;
  final DateTime nextNewMoon;
  final DateTime nextFullMoon;
}

/// Estimates the lunar phase for [dateTime] using the mean synodic month.
MoonPhaseInfo calculateMoonPhase(DateTime dateTime) {
  final utc = dateTime.toUtc();
  final elapsedDays =
      (utc.millisecondsSinceEpoch - _referenceNewMoon.millisecondsSinceEpoch) /
      86400000.0;
  var phaseFraction = (elapsedDays / synodicMonthDays) % 1.0;
  if (phaseFraction < 0) phaseFraction += 1.0;
  final ageDays = phaseFraction * synodicMonthDays;
  final illuminationPercent =
      (1 - math.cos(2 * math.pi * phaseFraction)) / 2 * 100;
  const names = [
    'New Moon',
    'Waxing Crescent',
    'First Quarter',
    'Waxing Gibbous',
    'Full Moon',
    'Waning Gibbous',
    'Last Quarter',
    'Waning Crescent',
  ];
  final index = ((phaseFraction * 8 + 0.5).floor()) % 8;
  final phaseName = names[index];
  final waxing = phaseFraction < 0.5;
  var daysUntilNewMoon = ((1 - phaseFraction) % 1.0) * synodicMonthDays;
  if (phaseFraction < 1e-9 || 1 - phaseFraction < 1e-9) {
    daysUntilNewMoon = 0;
  }
  var daysUntilFullMoon = ((0.5 - phaseFraction) % 1.0) * synodicMonthDays;
  if ((phaseFraction - 0.5).abs() < 1e-9) daysUntilFullMoon = 0;
  return MoonPhaseInfo(
    phaseFraction: phaseFraction,
    ageDays: ageDays,
    illuminationPercent: illuminationPercent,
    phaseName: phaseName,
    waxing: waxing,
    daysUntilNewMoon: daysUntilNewMoon,
    daysUntilFullMoon: daysUntilFullMoon,
    nextNewMoon: utc.add(
      Duration(milliseconds: (daysUntilNewMoon * 86400000).round()),
    ),
    nextFullMoon: utc.add(
      Duration(milliseconds: (daysUntilFullMoon * 86400000).round()),
    ),
  );
}

String _formatDate(DateTime value) {
  final local = value.toLocal();
  final year = local.year.toString().padLeft(4, '0');
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

String _formatTime(DateTime value) {
  final local = value.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

class MoonPhaseScreen extends StatefulWidget {
  const MoonPhaseScreen({super.key});

  @override
  State<MoonPhaseScreen> createState() => _MoonPhaseScreenState();
}

class _MoonPhaseScreenState extends State<MoonPhaseScreen> {
  late DateTime _dateTime;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _dateTime = DateTime(now.year, now.month, now.day, 12);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateTime,
      firstDate: DateTime(1900),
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
    final info = calculateMoonPhase(_dateTime);
    final report = [
      'Moon phase: ${info.phaseName}',
      'Illumination: ${info.illuminationPercent.toStringAsFixed(1)}%',
      'Moon age: ${info.ageDays.toStringAsFixed(2)} days',
      'Next full moon: ${_formatDate(info.nextFullMoon)} '
          '(${info.daysUntilFullMoon.toStringAsFixed(1)} days)',
      'Next new moon: ${_formatDate(info.nextNewMoon)} '
          '(${info.daysUntilNewMoon.toStringAsFixed(1)} days)',
    ].join('\n');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Moon Phase Calculator'),
        actions: [CopyButton(text: report, label: 'Result')],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Estimate the lunar phase, illumination percentage, moon age, '
                  'and upcoming new and full moons for any date.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    SizedBox(
                      width: 52,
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
                      width: 52,
                      child: Text('Time', style: theme.textTheme.labelLarge),
                    ),
                    OutlinedButton.icon(
                      onPressed: _pickTime,
                      icon: const Icon(Icons.access_time),
                      label: Text(_formatTime(_dateTime)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Moon phase',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          info.phaseName,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _MoonRow(
                          label: 'Illumination',
                          value:
                              '${info.illuminationPercent.toStringAsFixed(1)}%',
                        ),
                        _MoonRow(
                          label: 'Moon age',
                          value: '${info.ageDays.toStringAsFixed(2)} days',
                        ),
                        _MoonRow(
                          label: 'Lunar cycle',
                          value:
                              '${(info.phaseFraction * 100).toStringAsFixed(1)}%'
                              ' · ${info.waxing ? 'Waxing' : 'Waning'}',
                        ),
                        _MoonRow(
                          label: 'Next full moon',
                          value:
                              '${_formatDate(info.nextFullMoon)} '
                              '(${info.daysUntilFullMoon.toStringAsFixed(1)} d)',
                        ),
                        _MoonRow(
                          label: 'Next new moon',
                          value:
                              '${_formatDate(info.nextNewMoon)} '
                              '(${info.daysUntilNewMoon.toStringAsFixed(1)} d)',
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          ToolStatusBar(
            info: [
              info.phaseName,
              '${info.illuminationPercent.toStringAsFixed(0)}% lit',
              '${info.ageDays.toStringAsFixed(1)} d',
            ],
          ),
        ],
      ),
    );
  }
}

class _MoonRow extends StatelessWidget {
  const _MoonRow({required this.label, required this.value});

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
