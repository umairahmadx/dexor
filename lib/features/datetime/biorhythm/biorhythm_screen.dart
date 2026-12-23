import 'dart:math' as math;

import 'package:flutter/material.dart';

class BiorhythmCycle {
  const BiorhythmCycle({
    required this.name,
    required this.period,
    required this.value,
    required this.dayInCycle,
    required this.state,
    required this.percent,
  });

  final String name;
  final int period;
  final double value;
  final int dayInCycle;
  final String state;
  final int percent;
}

class BiorhythmResult {
  const BiorhythmResult({
    required this.physical,
    required this.emotional,
    required this.intellectual,
    required this.report,
  });

  final BiorhythmCycle physical;
  final BiorhythmCycle emotional;
  final BiorhythmCycle intellectual;
  final String report;
}

/// Parses a date string in yyyy-mm-dd format.
DateTime parseBiorhythmDate(String input) {
  final trimmed = input.trim();
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(trimmed);
  if (match == null) {
    throw FormatException('Expected date in yyyy-mm-dd format, got "$input".');
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final date = DateTime.utc(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    throw FormatException('Invalid calendar date "$input".');
  }
  return date;
}

DateTime _dateOnlyUtc(DateTime value) =>
    DateTime.utc(value.year, value.month, value.day);

int _daysBetween(DateTime birth, DateTime target) {
  final start = _dateOnlyUtc(birth);
  final end = _dateOnlyUtc(target);
  return end.difference(start).inDays;
}

BiorhythmCycle _cycleFor({
  required String name,
  required int period,
  required int days,
}) {
  final value = math.sin(2 * math.pi * days / period);
  final dayInCycle = ((days % period) + period) % period + 1;
  final String state;
  if (value.abs() < 0.05) {
    state = 'Critical';
  } else if (value >= 0.5) {
    state = 'High';
  } else if (value <= -0.5) {
    state = 'Low';
  } else {
    state = 'Neutral';
  }
  return BiorhythmCycle(
    name: name,
    period: period,
    value: value,
    dayInCycle: dayInCycle,
    state: state,
    percent: (value * 100).round(),
  );
}

/// Computes physical, emotional, and intellectual biorhythm cycles.
BiorhythmResult calculateBiorhythm(DateTime birth, DateTime target) {
  final days = _daysBetween(birth, target);
  final physical = _cycleFor(name: 'Physical', period: 23, days: days);
  final emotional = _cycleFor(name: 'Emotional', period: 28, days: days);
  final intellectual = _cycleFor(name: 'Intellectual', period: 33, days: days);
  final report = [
    'Days since birth: $days',
    for (final cycle in [physical, emotional, intellectual])
      '${cycle.name}: ${cycle.percent >= 0 ? '+' : ''}${cycle.percent}% '
          '(${cycle.state}, day ${cycle.dayInCycle} of ${cycle.period})',
  ].join('\n');
  return BiorhythmResult(
    physical: physical,
    emotional: emotional,
    intellectual: intellectual,
    report: report,
  );
}

class BiorhythmScreen extends StatefulWidget {
  const BiorhythmScreen({super.key});

  @override
  State<BiorhythmScreen> createState() => _BiorhythmScreenState();
}

class _BiorhythmScreenState extends State<BiorhythmScreen> {
  final _birthController = TextEditingController(text: '1990-06-15');
  late final TextEditingController _targetController;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    _targetController = TextEditingController(text: '${now.year}-$month-$day');
  }

  @override
  void dispose() {
    _birthController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    BiorhythmResult? result;
    var days = 0;
    var error = '';
    try {
      final birth = parseBiorhythmDate(_birthController.text);
      final target = parseBiorhythmDate(_targetController.text);
      result = calculateBiorhythm(birth, target);
      days = _daysBetween(birth, target);
    } on FormatException catch (caught) {
      error = caught.message;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Biorhythm Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Compare a birth date and target date to see physical (23-day), '
            'emotional (28-day), and intellectual (33-day) biorhythm cycles.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _birthController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Birth date',
                    hintText: 'yyyy-mm-dd',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _targetController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Target date',
                    hintText: 'yyyy-mm-dd',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Biorhythm',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (result != null) ...[
                    Text('Days since birth: $days'),
                    const SizedBox(height: 8),
                    for (final cycle in [
                      result.physical,
                      result.emotional,
                      result.intellectual,
                    ]) ...[
                      Text(
                        '${cycle.name}: '
                        '${cycle.percent >= 0 ? '+' : ''}${cycle.percent}% '
                        '— ${cycle.state} '
                        '(day ${cycle.dayInCycle} of ${cycle.period})',
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(value: (cycle.value + 1) / 2),
                      const SizedBox(height: 8),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
