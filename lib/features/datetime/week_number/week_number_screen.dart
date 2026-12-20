import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../age_calculator/age_calculator_screen.dart'
    show formatIsoDate, parseIsoDate;

class WeekInfo {
  const WeekInfo({
    required this.date,
    required this.isoWeekYear,
    required this.isoWeekNumber,
    required this.isoWeekday,
    required this.weekdayName,
    required this.dayOfYear,
    required this.daysInYear,
    required this.daysRemainingInYear,
    required this.quarter,
    required this.daysInMonth,
    required this.isLeapYear,
    required this.weekStart,
    required this.weekEnd,
  });

  final DateTime date;
  final int isoWeekYear;
  final int isoWeekNumber;
  final int isoWeekday;
  final String weekdayName;
  final int dayOfYear;
  final int daysInYear;
  final int daysRemainingInYear;
  final int quarter;
  final int daysInMonth;
  final bool isLeapYear;
  final DateTime weekStart;
  final DateTime weekEnd;
}

bool _isLeapYear(int year) =>
    (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;

int _daysInMonth(int year, int month) {
  const lengths = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
  if (month == 2 && _isLeapYear(year)) return 29;
  return lengths[month - 1];
}

const _weekdayNames = <String>[
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// Computes ISO week information and calendar facts for a date.
WeekInfo weekInfoFor(DateTime date) {
  final day = DateTime.utc(date.year, date.month, date.day);
  final weekday = day.weekday;
  final thursday = day.add(Duration(days: 4 - weekday));
  final isoWeekYear = thursday.year;
  final januaryFirst = DateTime.utc(isoWeekYear, 1, 1);
  final isoWeekNumber = (thursday.difference(januaryFirst).inDays ~/ 7) + 1;
  final dayOfYear = day.difference(DateTime.utc(day.year, 1, 1)).inDays + 1;
  final leap = _isLeapYear(day.year);
  final daysInYear = leap ? 366 : 365;
  final weekStart = day.subtract(Duration(days: weekday - 1));
  final weekEnd = weekStart.add(const Duration(days: 6));
  return WeekInfo(
    date: day,
    isoWeekYear: isoWeekYear,
    isoWeekNumber: isoWeekNumber,
    isoWeekday: weekday,
    weekdayName: _weekdayNames[weekday - 1],
    dayOfYear: dayOfYear,
    daysInYear: daysInYear,
    daysRemainingInYear: daysInYear - dayOfYear,
    quarter: (day.month - 1) ~/ 3 + 1,
    daysInMonth: _daysInMonth(day.year, day.month),
    isLeapYear: leap,
    weekStart: weekStart,
    weekEnd: weekEnd,
  );
}

String _weekReport(WeekInfo info) {
  final buffer = StringBuffer()
    ..writeln('Date: ${formatIsoDate(info.date)}')
    ..writeln(
      'ISO week: W${info.isoWeekNumber.toString().padLeft(2, '0')} (${info.isoWeekYear})',
    )
    ..writeln('Weekday: ${info.weekdayName} (${info.isoWeekday}/7)')
    ..writeln(
      'Week range: ${formatIsoDate(info.weekStart)} to ${formatIsoDate(info.weekEnd)}',
    )
    ..writeln('Day of year: ${info.dayOfYear} of ${info.daysInYear}')
    ..writeln('Quarter: Q${info.quarter}')
    ..writeln('Days in month: ${info.daysInMonth}')
    ..writeln('Leap year: ${info.isLeapYear ? 'Yes' : 'No'}')
    ..writeln('Days remaining in year: ${info.daysRemainingInYear}');
  return buffer.toString().trimRight();
}

class WeekNumberScreen extends StatefulWidget {
  const WeekNumberScreen({super.key});

  @override
  State<WeekNumberScreen> createState() => _WeekNumberScreenState();
}

class _WeekNumberScreenState extends State<WeekNumberScreen> {
  final _dateController = TextEditingController(
    text: formatIsoDate(DateTime.now()),
  );

  @override
  void dispose() {
    _dateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    WeekInfo? info;
    var error = '';
    final input = _dateController.text.trim();
    if (input.isNotEmpty) {
      try {
        info = weekInfoFor(parseIsoDate(input));
      } on FormatException catch (exception) {
        error = exception.message;
      }
    }
    final report = info == null ? '' : _weekReport(info);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Week Number Calculator'),
        actions: [
          if (report.isNotEmpty)
            CopyButton(text: report, label: 'Copy calendar info'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextField(
                  controller: _dateController,
                  keyboardType: TextInputType.datetime,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Date (YYYY-MM-DD)',
                    hintText: '2024-12-30',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                if (error.isNotEmpty)
                  Text(
                    error,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.red,
                    ),
                  )
                else if (info != null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ISO week',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SelectableText(
                            'W${info.isoWeekNumber.toString().padLeft(2, '0')} · ${info.isoWeekYear}',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _row(
                            theme,
                            'Weekday',
                            '${info.weekdayName} (${info.isoWeekday}/7)',
                          ),
                          _row(
                            theme,
                            'Week starts',
                            formatIsoDate(info.weekStart),
                          ),
                          _row(theme, 'Week ends', formatIsoDate(info.weekEnd)),
                          _row(
                            theme,
                            'Day of year',
                            '${info.dayOfYear} of ${info.daysInYear}',
                          ),
                          _row(theme, 'Quarter', 'Q${info.quarter}'),
                          _row(theme, 'Days in month', '${info.daysInMonth}'),
                          _row(
                            theme,
                            'Leap year',
                            info.isLeapYear ? 'Yes' : 'No',
                          ),
                          _row(
                            theme,
                            'Days remaining',
                            '${info.daysRemainingInYear}',
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Text(
                    'Enter a date in YYYY-MM-DD format.',
                    style: theme.textTheme.bodyMedium,
                  ),
              ],
            ),
          ),
          ToolStatusBar(
            info: [
              if (error.isNotEmpty) 'Invalid date',
              if (info != null)
                'Week ${info.isoWeekNumber}, ${info.isoWeekYear}',
              if (info != null) info.weekdayName,
              if (info != null) 'Day ${info.dayOfYear}/${info.daysInYear}',
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: Text(value, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
