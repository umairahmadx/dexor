import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class FederalHoliday {
  const FederalHoliday({
    required this.name,
    required this.date,
    required this.observedDate,
  });

  final String name;
  final DateTime date;
  final DateTime observedDate;

  bool get isShifted => date != observedDate;
  String get dateLabel => formatFederalHolidayDate(date);
  String get observedLabel => formatFederalHolidayDate(observedDate);

  String get displayLabel =>
      isShifted ? '$dateLabel (observed $observedLabel)' : dateLabel;

  String get reportLine => isShifted
      ? '$name: $dateLabel (observed $observedLabel)'
      : '$name: $dateLabel';
}

String formatFederalHolidayDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

DateTime _observedDate(DateTime date) {
  if (date.weekday == DateTime.saturday) {
    return date.subtract(const Duration(days: 1));
  }
  if (date.weekday == DateTime.sunday) {
    return date.add(const Duration(days: 1));
  }
  return date;
}

DateTime _nthWeekdayOfMonth(int year, int month, int weekday, int occurrence) {
  final first = DateTime.utc(year, month, 1);
  final offset = (weekday - first.weekday + 7) % 7;
  return DateTime.utc(year, month, 1 + offset + (occurrence - 1) * 7);
}

DateTime _lastWeekdayOfMonth(int year, int month, int weekday) {
  final lastDay = DateTime.utc(
    year,
    month + 1,
    1,
  ).subtract(const Duration(days: 1));
  final offset = (lastDay.weekday - weekday + 7) % 7;
  return DateTime.utc(year, month, lastDay.day - offset);
}

DateTime _fixedHoliday(int year, int month, int day) =>
    DateTime.utc(year, month, day);

/// Returns the US federal holidays for [year] in chronological order, with
/// observed dates for holidays falling on weekends.
List<FederalHoliday> federalHolidaysForYear(int year) {
  if (year < 1900 || year > 9999) {
    throw ArgumentError('Year must be between 1900 and 9999.');
  }
  final actualDates = <({String name, DateTime date})>[
    (name: "New Year's Day", date: _fixedHoliday(year, 1, 1)),
    (
      name: 'Martin Luther King Jr. Day',
      date: _nthWeekdayOfMonth(year, 1, DateTime.monday, 3),
    ),
    (
      name: "Washington's Birthday",
      date: _nthWeekdayOfMonth(year, 2, DateTime.monday, 3),
    ),
    (name: 'Memorial Day', date: _lastWeekdayOfMonth(year, 5, DateTime.monday)),
    if (year >= 2021)
      (
        name: 'Juneteenth National Independence Day',
        date: _fixedHoliday(year, 6, 19),
      ),
    (name: 'Independence Day', date: _fixedHoliday(year, 7, 4)),
    (name: 'Labor Day', date: _nthWeekdayOfMonth(year, 9, DateTime.monday, 1)),
    (
      name: 'Columbus Day',
      date: _nthWeekdayOfMonth(year, 10, DateTime.monday, 2),
    ),
    (name: 'Veterans Day', date: _fixedHoliday(year, 11, 11)),
    (
      name: 'Thanksgiving Day',
      date: _nthWeekdayOfMonth(year, 11, DateTime.thursday, 4),
    ),
    (name: 'Christmas Day', date: _fixedHoliday(year, 12, 25)),
  ];
  actualDates.sort((a, b) => a.date.compareTo(b.date));
  return [
    for (final holiday in actualDates)
      FederalHoliday(
        name: holiday.name,
        date: holiday.date,
        observedDate: _observedDate(holiday.date),
      ),
  ];
}

/// Formats the holiday schedule as a readable report.
String formatFederalHolidayReport(int year, List<FederalHoliday> holidays) {
  final lines = <String>['US Federal Holidays ($year)'];
  for (final holiday in holidays) {
    lines.add(holiday.reportLine);
  }
  if (year < 2021) {
    lines.add('(Juneteenth is included starting with the 2021 holiday year.)');
  }
  return lines.join('\n');
}

class UsFederalHolidaysScreen extends StatefulWidget {
  const UsFederalHolidaysScreen({super.key});

  @override
  State<UsFederalHolidaysScreen> createState() =>
      _UsFederalHolidaysScreenState();
}

class _UsFederalHolidaysScreenState extends State<UsFederalHolidaysScreen> {
  final _controller = TextEditingController(text: '2026');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    List<FederalHoliday> holidays = const [];
    var year = 0;
    var error = '';
    final rawYear = _controller.text.trim();
    if (rawYear.isNotEmpty) {
      try {
        final parsed = int.tryParse(rawYear);
        if (parsed == null) {
          throw const FormatException('Enter an integer year.');
        }
        holidays = federalHolidaysForYear(parsed);
        year = parsed;
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    final report = holidays.isEmpty
        ? ''
        : formatFederalHolidayReport(year, holidays);
    return Scaffold(
      appBar: AppBar(title: const Text('US Federal Holidays Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'List US federal holidays for any year with dates and observed '
            'weekday shifts for holidays that fall on weekends.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            onChanged: (_) => setState(() {}),
            keyboardType: TextInputType.number,
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Year',
              helperText: 'Four-digit year from 1900 to 9999.',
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
                          'Federal holidays',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (holidays.isNotEmpty) ...[
                    Text(
                      '${holidays.length} federal holidays in $year',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    for (final holiday in holidays) _holidayRow(theme, holiday),
                  ] else
                    Text(
                      'Enter a year to list federal holidays.',
                      style: theme.textTheme.bodyMedium,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _holidayRow(ThemeData theme, FederalHoliday holiday) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Text(
              holiday.name,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: Text(
              holiday.displayLabel,
              textAlign: TextAlign.right,
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
