import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const calendarMonthNames = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// Returns the ISO 8601 week number for the week containing [date].
int isoWeekNumber(DateTime date) {
  final day = DateTime(date.year, date.month, date.day);
  final thursday = day.add(Duration(days: 4 - day.weekday));
  final yearStart = DateTime(thursday.year, 1, 1);
  final firstThursday = yearStart.add(
    Duration(days: (4 - yearStart.weekday + 7) % 7),
  );
  return 1 + thursday.difference(firstThursday).inDays ~/ 7;
}

String _centerCalendarTitle(String title, int width) {
  if (title.length >= width) return title;
  final left = (width - title.length) ~/ 2;
  final right = width - title.length - left;
  return '${List<String>.filled(left, ' ').join()}$title'
      '${List<String>.filled(right, ' ').join()}';
}

/// Generates a plain-text month calendar with optional ISO week numbers.
String generateMonthCalendar(
  int year,
  int month, {
  bool weekStartsMonday = true,
  bool showWeekNumbers = false,
}) {
  if (year < 1 || year > 9999) {
    throw ArgumentError('Year must be between 1 and 9999.');
  }
  if (month < 1 || month > 12) {
    throw ArgumentError('Month must be between 1 and 12.');
  }
  final firstDay = DateTime(year, month, 1);
  final daysInMonth = DateTime(year, month + 1, 0).day;
  final startOffset = weekStartsMonday
      ? firstDay.weekday - 1
      : firstDay.weekday % 7;
  final headers = weekStartsMonday
      ? const ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su']
      : const ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'];
  final headerRow = headers.map((header) => header.padLeft(2)).join(' ');
  final title = '${calendarMonthNames[month - 1]} $year';
  final totalWidth = showWeekNumbers ? 24 : 20;
  final lines = <String>[
    _centerCalendarTitle(title, totalWidth),
    if (showWeekNumbers) 'Wk  $headerRow' else headerRow,
  ];
  var day = 1;
  var offsetRemaining = startOffset;
  var rowIndex = 0;
  while (day <= daysInMonth) {
    final cells = <String>[];
    for (var column = 0; column < 7; column++) {
      if (offsetRemaining > 0) {
        cells.add('  ');
        offsetRemaining--;
      } else if (day <= daysInMonth) {
        cells.add(day.toString().padLeft(2));
        day++;
      } else {
        cells.add('  ');
      }
    }
    final rowStart = firstDay.add(Duration(days: rowIndex * 7 - startOffset));
    final monday = weekStartsMonday
        ? rowStart
        : rowStart.add(const Duration(days: 1));
    final weekNumber = isoWeekNumber(monday);
    final row = cells.join(' ');
    lines.add(
      showWeekNumbers ? '${weekNumber.toString().padLeft(2, '0')}  $row' : row,
    );
    rowIndex++;
  }
  return lines.join('\n');
}

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late final TextEditingController _yearController;
  late int _month;
  String _weekStart = 'monday';
  bool _showWeekNumbers = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _yearController = TextEditingController(text: '${now.year}');
    _month = now.month;
  }

  @override
  void dispose() {
    _yearController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final year = int.tryParse(_yearController.text.trim());
    final weekStartsMonday = _weekStart == 'monday';
    var calendar = '';
    var error = '';
    if (year == null) {
      error = 'Enter a whole-number year (1–9999).';
    } else {
      try {
        calendar = generateMonthCalendar(
          year,
          _month,
          weekStartsMonday: weekStartsMonday,
          showWeekNumbers: _showWeekNumbers,
        );
      } on ArgumentError catch (exception) {
        error = '${exception.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Calendar Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate a printable plain-text month calendar with Monday or '
            'Sunday week starts and optional ISO week numbers.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _yearController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Year',
              helperText: '1–9999.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            isExpanded: true,
            initialValue: _month,
            decoration: const InputDecoration(
              labelText: 'Month',
              border: OutlineInputBorder(),
            ),
            items: [
              for (var month = 1; month <= 12; month++)
                DropdownMenuItem(
                  value: month,
                  child: Text(calendarMonthNames[month - 1]),
                ),
            ],
            onChanged: (value) => setState(() => _month = value ?? 1),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _weekStart,
            decoration: const InputDecoration(
              labelText: 'Week starts on',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'monday', child: Text('Monday')),
              DropdownMenuItem(value: 'sunday', child: Text('Sunday')),
            ],
            onChanged: (value) =>
                setState(() => _weekStart = value ?? 'monday'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Show ISO week numbers'),
            subtitle: const Text('Adds a week-number column to the calendar.'),
            value: _showWeekNumbers,
            onChanged: (value) => setState(() => _showWeekNumbers = value),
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
                          'Calendar',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: calendar),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: calendar,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 8,
                    maxLines: 16,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '${calendarMonthNames[_month - 1]} ${year ?? ''}'.trim(),
              weekStartsMonday ? 'Monday start' : 'Sunday start',
            ],
          ),
        ],
      ),
    );
  }
}
