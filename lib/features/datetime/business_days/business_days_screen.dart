import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../age_calculator/age_calculator_screen.dart'
    show formatIsoDate, parseIsoDate;

class BusinessDaysResult {
  const BusinessDaysResult({
    required this.start,
    required this.end,
    required this.calendarDays,
    required this.businessDays,
    required this.weekendDays,
    required this.holidaysExcluded,
  });

  final DateTime start;
  final DateTime end;
  final int calendarDays;
  final int businessDays;
  final int weekendDays;
  final int holidaysExcluded;

  String get report => [
    'Start: ${formatIsoDate(start)}',
    'End: ${formatIsoDate(end)}',
    'Calendar days: $calendarDays',
    'Business days: $businessDays',
    'Weekend days: $weekendDays',
    'Holidays excluded: $holidaysExcluded',
  ].join('\n');
}

DateTime _dateOnly(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);

bool _isWeekend(DateTime date) =>
    date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;

String weekdayLabel(DateTime date) {
  const names = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  return names[date.weekday - 1];
}

/// Parses comma, semicolon, or whitespace-separated `YYYY-MM-DD` holidays.
List<DateTime> parseHolidayDates(String input) {
  final tokens = input
      .split(RegExp(r'[\s,;]+'))
      .map((token) => token.trim())
      .where((token) => token.isNotEmpty);
  final dates = <DateTime>[];
  for (final token in tokens) {
    try {
      dates.add(_dateOnly(parseIsoDate(token)));
    } on FormatException {
      throw FormatException('Invalid holiday date "$token". Use YYYY-MM-DD.');
    }
  }
  dates.sort((a, b) => a.compareTo(b));
  final unique = <DateTime>[];
  for (final date in dates) {
    if (unique.isEmpty || unique.last != date) unique.add(date);
  }
  return unique;
}

/// Counts weekdays from [start] through [end] inclusive, excluding holidays.
BusinessDaysResult calculateBusinessDays(
  DateTime start,
  DateTime end, {
  Iterable<DateTime> holidays = const [],
}) {
  final first = _dateOnly(start);
  final last = _dateOnly(end);
  if (last.isBefore(first)) {
    throw ArgumentError('End date must be on or after the start date.');
  }
  final holidaySet = holidays.map(_dateOnly).toSet();
  var businessDays = 0;
  var weekendDays = 0;
  var holidaysExcluded = 0;
  for (
    var day = first;
    !day.isAfter(last);
    day = day.add(const Duration(days: 1))
  ) {
    if (_isWeekend(day)) {
      weekendDays++;
    } else if (holidaySet.contains(day)) {
      holidaysExcluded++;
    } else {
      businessDays++;
    }
  }
  return BusinessDaysResult(
    start: first,
    end: last,
    calendarDays: last.difference(first).inDays + 1,
    businessDays: businessDays,
    weekendDays: weekendDays,
    holidaysExcluded: holidaysExcluded,
  );
}

/// Adds (or subtracts, for negative values) business days to [start],
/// skipping weekends and optional holidays.
DateTime addBusinessDaysWithHolidays(
  DateTime start,
  int businessDays, {
  Iterable<DateTime> holidays = const [],
}) {
  if (businessDays.abs() > 100000) {
    throw ArgumentError(
      'Business day offset must be between -100000 and 100000.',
    );
  }
  final holidaySet = holidays.map(_dateOnly).toSet();
  var cursor = _dateOnly(start);
  if (businessDays == 0) return cursor;
  final step = businessDays > 0 ? 1 : -1;
  var remaining = businessDays.abs();
  while (remaining > 0) {
    cursor = cursor.add(Duration(days: step));
    if (_isWeekend(cursor) || holidaySet.contains(cursor)) continue;
    remaining--;
  }
  return cursor;
}

class BusinessDaysScreen extends StatefulWidget {
  const BusinessDaysScreen({super.key});

  @override
  State<BusinessDaysScreen> createState() => _BusinessDaysScreenState();
}

enum BusinessDaysMode { between, add }

class _BusinessDaysScreenState extends State<BusinessDaysScreen> {
  BusinessDaysMode _mode = BusinessDaysMode.between;
  late final TextEditingController _startController;
  late final TextEditingController _endController;
  late final TextEditingController _holidaysController;
  final _daysController = TextEditingController(text: '5');

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startController = TextEditingController(text: formatIsoDate(now));
    _endController = TextEditingController(
      text: formatIsoDate(now.add(const Duration(days: 30))),
    );
    _holidaysController = TextEditingController();
  }

  @override
  void dispose() {
    _startController.dispose();
    _endController.dispose();
    _holidaysController.dispose();
    _daysController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    BusinessDaysResult? betweenResult;
    DateTime? adjustedResult;
    DateTime? parsedStart;
    int? offsetDays;
    var error = '';
    if (_startController.text.trim().isNotEmpty) {
      try {
        final start = parseIsoDate(_startController.text.trim());
        if (_mode == BusinessDaysMode.between) {
          if (_endController.text.trim().isNotEmpty) {
            final end = parseIsoDate(_endController.text.trim());
            final holidays = parseHolidayDates(_holidaysController.text);
            betweenResult = calculateBusinessDays(
              start,
              end,
              holidays: holidays,
            );
          }
        } else if (_daysController.text.trim().isNotEmpty) {
          final days = int.tryParse(_daysController.text.trim());
          if (days == null) {
            throw const FormatException(
              'Enter a whole number of business days.',
            );
          }
          final holidays = parseHolidayDates(_holidaysController.text);
          adjustedResult = addBusinessDaysWithHolidays(
            start,
            days,
            holidays: holidays,
          );
          parsedStart = start;
          offsetDays = days;
        }
      } on FormatException catch (exception) {
        error = exception.message;
      } on ArgumentError catch (exception) {
        error = '${exception.message}';
      }
    }
    final report = betweenResult != null
        ? betweenResult.report
        : adjustedResult != null
        ? [
            'Start: ${formatIsoDate(parsedStart!)}',
            'Business days: $offsetDays',
            'Result: ${formatIsoDate(adjustedResult)} '
                '(${weekdayLabel(adjustedResult)})',
          ].join('\n')
        : '';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Business Days Calculator'),
        actions: [
          if (report.isNotEmpty) CopyButton(text: report, label: 'Result'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Count weekdays between two dates or add/subtract business days, '
            'optionally excluding holiday dates.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<BusinessDaysMode>(
            initialValue: _mode,
            decoration: const InputDecoration(
              labelText: 'Calculation mode',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(
                value: BusinessDaysMode.between,
                child: Text('Count between dates'),
              ),
              DropdownMenuItem(
                value: BusinessDaysMode.add,
                child: Text('Add business days'),
              ),
            ],
            onChanged: (value) {
              setState(() {
                _mode = value ?? BusinessDaysMode.between;
              });
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _startController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Start date',
              hintText: 'YYYY-MM-DD',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          if (_mode == BusinessDaysMode.between)
            TextField(
              controller: _endController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'End date',
                hintText: 'YYYY-MM-DD',
                helperText:
                    'Counts weekdays from start through end, inclusive.',
                border: OutlineInputBorder(),
              ),
            )
          else
            TextField(
              controller: _daysController,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Business days',
                helperText: 'Use a negative number to subtract business days.',
                border: OutlineInputBorder(),
              ),
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _holidaysController,
            minLines: 1,
            maxLines: 3,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Holidays (optional)',
              hintText: '2024-12-25, 2025-01-01',
              helperText:
                  'Comma or newline separated YYYY-MM-DD dates to exclude.',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
            ),
          ],
          if (betweenResult != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _BusinessRow(
                      label: 'Business days',
                      value: '${betweenResult.businessDays}',
                    ),
                    _BusinessRow(
                      label: 'Calendar days',
                      value: '${betweenResult.calendarDays}',
                    ),
                    _BusinessRow(
                      label: 'Weekend days',
                      value: '${betweenResult.weekendDays}',
                    ),
                    _BusinessRow(
                      label: 'Holidays excluded',
                      value: '${betweenResult.holidaysExcluded}',
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (adjustedResult != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _BusinessRow(
                      label: 'Start date',
                      value: formatIsoDate(parsedStart!),
                    ),
                    _BusinessRow(
                      label: 'Business days',
                      value: offsetDays! > 0 ? '+$offsetDays' : '$offsetDays',
                    ),
                    _BusinessRow(
                      label: 'Result date',
                      value: formatIsoDate(adjustedResult),
                    ),
                    _BusinessRow(
                      label: 'Weekday',
                      value: weekdayLabel(adjustedResult),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BusinessRow extends StatelessWidget {
  const _BusinessRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 135,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );
  }
}
