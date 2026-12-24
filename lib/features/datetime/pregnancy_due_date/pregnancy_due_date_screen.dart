import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

/// Gestational age expressed in completed weeks and days.
class PregnancyAge {
  const PregnancyAge(this.totalDays);

  final int totalDays;

  int get weeks => totalDays ~/ 7;
  int get days => totalDays % 7;

  String get label => '$weeks week(s) $days day(s)';
}

/// Estimated pregnancy dates derived from the last menstrual period.
class PregnancyEstimate {
  const PregnancyEstimate({
    required this.lastPeriodStart,
    required this.cycleLengthDays,
    required this.estimatedLmp,
  });

  final DateTime lastPeriodStart;
  final int cycleLengthDays;
  final DateTime estimatedLmp;

  DateTime get dueDate => estimatedLmp.add(const Duration(days: 280));
  DateTime get conceptionDate => estimatedLmp.add(const Duration(days: 14));
  DateTime get secondTrimesterDate =>
      estimatedLmp.add(const Duration(days: 98));
  DateTime get thirdTrimesterDate =>
      estimatedLmp.add(const Duration(days: 196));

  PregnancyAge gestationalAgeOn(DateTime date) {
    final normalized = DateTime.utc(date.year, date.month, date.day);
    final days = normalized.difference(estimatedLmp).inDays;
    if (days < 0) {
      throw ArgumentError(
        'Reference date cannot be before the estimated last menstrual period.',
      );
    }
    return PregnancyAge(days);
  }
}

/// Formats a date as zero-padded `YYYY-MM-DD`.
String formatPregnancyDate(DateTime date) {
  return '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

/// Estimates pregnancy dates using Naegele's rule adjusted for cycle length.
PregnancyEstimate calculatePregnancyDueDate(
  DateTime lastPeriodStart, {
  int cycleLengthDays = 28,
}) {
  if (cycleLengthDays < 20 || cycleLengthDays > 45) {
    throw ArgumentError('Cycle length must be between 20 and 45 days.');
  }
  final lmp = DateTime.utc(
    lastPeriodStart.year,
    lastPeriodStart.month,
    lastPeriodStart.day,
  );
  final adjustedLmp = lmp.add(Duration(days: cycleLengthDays - 28));
  return PregnancyEstimate(
    lastPeriodStart: lmp,
    cycleLengthDays: cycleLengthDays,
    estimatedLmp: adjustedLmp,
  );
}

DateTime _parsePregnancyDate(String input) {
  final match = RegExp(
    r'^(\d{4})-(\d{1,2})-(\d{1,2})$',
  ).firstMatch(input.trim());
  if (match == null) {
    throw const FormatException(
      'Enter the first day of the last period as YYYY-MM-DD.',
    );
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  if (month < 1 || month > 12) {
    throw const FormatException('Month must be between 1 and 12.');
  }
  final date = DateTime.utc(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    throw const FormatException('Invalid calendar date.');
  }
  return date;
}

String _defaultLmpDate() {
  return formatPregnancyDate(DateTime.now().subtract(const Duration(days: 56)));
}

class PregnancyDueDateScreen extends StatefulWidget {
  const PregnancyDueDateScreen({super.key});

  @override
  State<PregnancyDueDateScreen> createState() => _PregnancyDueDateScreenState();
}

class _PregnancyDueDateScreenState extends State<PregnancyDueDateScreen> {
  final _lmpController = TextEditingController(text: _defaultLmpDate());
  final _cycleController = TextEditingController(text: '28');

  @override
  void dispose() {
    _lmpController.dispose();
    _cycleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    PregnancyEstimate? estimate;
    var ageLabel = '';
    var error = '';
    try {
      final lmp = _parsePregnancyDate(_lmpController.text);
      final cycle = int.tryParse(_cycleController.text.trim());
      if (cycle == null) {
        throw const FormatException('Cycle length must be a whole number.');
      }
      estimate = calculatePregnancyDueDate(lmp, cycleLengthDays: cycle);
      try {
        ageLabel = estimate.gestationalAgeOn(DateTime.now()).label;
      } on ArgumentError {
        ageLabel = 'Not started';
      }
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final summary = estimate == null
        ? ''
        : [
            'LMP: ${formatPregnancyDate(estimate.lastPeriodStart)}',
            'Cycle length: ${estimate.cycleLengthDays} days',
            'Due date: ${formatPregnancyDate(estimate.dueDate)}',
            'Conception: ${formatPregnancyDate(estimate.conceptionDate)}',
            'Second trimester: '
                '${formatPregnancyDate(estimate.secondTrimesterDate)}',
            'Third trimester: '
                '${formatPregnancyDate(estimate.thirdTrimesterDate)}',
          ].join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('Pregnancy Due Date Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            "Estimate a due date and pregnancy milestones using Naegele's rule "
            'with an optional cycle-length adjustment.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _lmpController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'First day of last period (YYYY-MM-DD)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _cycleController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Cycle length (days)',
              border: OutlineInputBorder(),
            ),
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Pregnancy timeline',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: summary),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (estimate != null) ...[
                    _PregnancyRow(
                      label: 'Estimated due date',
                      value: formatPregnancyDate(estimate.dueDate),
                    ),
                    _PregnancyRow(
                      label: 'Conception / ovulation',
                      value: formatPregnancyDate(estimate.conceptionDate),
                    ),
                    _PregnancyRow(
                      label: 'Second trimester starts',
                      value: formatPregnancyDate(estimate.secondTrimesterDate),
                    ),
                    _PregnancyRow(
                      label: 'Third trimester starts',
                      value: formatPregnancyDate(estimate.thirdTrimesterDate),
                    ),
                    _PregnancyRow(
                      label: 'Gestational age today',
                      value: ageLabel,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Estimates use 280 days from the last menstrual period and are for '
            'informational purposes only, not medical advice.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _PregnancyRow extends StatelessWidget {
  const _PregnancyRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 168,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
        ],
      ),
    );
  }
}
