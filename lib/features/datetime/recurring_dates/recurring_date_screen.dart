import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const recurringDateUnits = <String>['day', 'week', 'month', 'year'];

const recurringDateUnitLabels = <String, String>{
  'day': 'Day',
  'week': 'Week',
  'month': 'Month',
  'year': 'Year',
};

int _daysInMonth(int year, int month) => DateTime.utc(year, month + 1, 0).day;

DateTime _addMonthsClamped(DateTime start, int months) {
  final totalMonths = start.year * 12 + (start.month - 1) + months;
  final year = totalMonths ~/ 12;
  final month = totalMonths % 12 + 1;
  final day = start.day < _daysInMonth(year, month)
      ? start.day
      : _daysInMonth(year, month);
  return DateTime.utc(year, month, day);
}

DateTime _addYearsClamped(DateTime start, int years) {
  final year = start.year + years;
  final day = start.day < _daysInMonth(year, start.month)
      ? start.day
      : _daysInMonth(year, start.month);
  return DateTime.utc(year, start.month, day);
}

/// Parses a strict `YYYY-MM-DD` date into a UTC date.
DateTime parseYmdDate(String input) {
  final text = input.trim();
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
  if (match == null) {
    throw FormatException('Invalid date "$input". Use YYYY-MM-DD.');
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  if (year < 1 || year > 9999 || month < 1 || month > 12) {
    throw FormatException('Invalid date "$input". Use YYYY-MM-DD.');
  }
  if (day < 1 || day > _daysInMonth(year, month)) {
    throw FormatException('Invalid date "$input". Use YYYY-MM-DD.');
  }
  return DateTime.utc(year, month, day);
}

String formatYmdDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

/// Generates repeating dates from [start] through [end] inclusive.
List<DateTime> generateRecurringDates(
  DateTime start,
  DateTime end, {
  String unit = 'day',
  int step = 1,
  int maxResults = 5000,
}) {
  if (!recurringDateUnits.contains(unit)) {
    throw ArgumentError('Unit must be day, week, month, or year.');
  }
  if (step < 1 || step > 1000) {
    throw ArgumentError('Step must be between 1 and 1000.');
  }
  if (maxResults < 1 || maxResults > 100000) {
    throw ArgumentError('Max results must be between 1 and 100,000.');
  }
  final normalizedStart = DateTime.utc(start.year, start.month, start.day);
  final normalizedEnd = DateTime.utc(end.year, end.month, end.day);
  if (normalizedEnd.isBefore(normalizedStart)) {
    throw ArgumentError('Start date must be on or before the end date.');
  }
  final results = <DateTime>[];
  for (var index = 0; ; index++) {
    final DateTime current;
    if (unit == 'week') {
      current = normalizedStart.add(Duration(days: index * step * 7));
    } else if (unit == 'month') {
      current = _addMonthsClamped(normalizedStart, index * step);
    } else if (unit == 'year') {
      current = _addYearsClamped(normalizedStart, index * step);
    } else {
      current = normalizedStart.add(Duration(days: index * step));
    }
    if (current.isAfter(normalizedEnd)) break;
    if (results.length >= maxResults) {
      throw ArgumentError('Date range generates more than $maxResults dates.');
    }
    results.add(current);
  }
  return results;
}

class RecurringDateScreen extends StatefulWidget {
  const RecurringDateScreen({super.key});

  @override
  State<RecurringDateScreen> createState() => _RecurringDateScreenState();
}

class _RecurringDateScreenState extends State<RecurringDateScreen> {
  final _startController = TextEditingController(text: '2026-01-01');
  final _endController = TextEditingController(text: '2026-12-31');
  final _stepController = TextEditingController(text: '1');
  String _unit = 'day';

  @override
  void dispose() {
    _startController.dispose();
    _endController.dispose();
    _stepController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final step = int.tryParse(_stepController.text.trim());
    var dates = <DateTime>[];
    var error = '';
    if (step == null) {
      error = 'Step must be a whole number.';
    } else {
      try {
        final start = parseYmdDate(_startController.text);
        final end = parseYmdDate(_endController.text);
        dates = generateRecurringDates(start, end, unit: _unit, step: step);
      } on FormatException catch (exception) {
        error = exception.message;
      } on ArgumentError catch (exception) {
        error = '${exception.message}';
      }
    }
    final output = dates.map(formatYmdDate).join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('Recurring Date Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate repeating dates across an inclusive range by day, week, '
            'month, or year with clamped month-end and leap-day handling.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _startController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'Start date',
                    hintText: 'YYYY-MM-DD',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _endController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'End date',
                    hintText: 'YYYY-MM-DD',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _unit,
                  decoration: const InputDecoration(
                    labelText: 'Interval unit',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: recurringDateUnits
                      .map(
                        (unit) => DropdownMenuItem(
                          value: unit,
                          child: Text(recurringDateUnitLabels[unit]!),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _unit = value ?? 'day'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _stepController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Step',
                    helperText: '1–1000.',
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Dates',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: output,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 10,
                    maxLines: 24,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '${dates.length} date(s)',
              recurringDateUnitLabels[_unit]!,
              'Step ${step ?? '?'}',
            ],
          ),
        ],
      ),
    );
  }
}
