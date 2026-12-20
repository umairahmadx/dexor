import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class AgeResult {
  const AgeResult({
    required this.years,
    required this.months,
    required this.days,
    required this.totalDays,
    required this.totalWeeks,
    required this.nextBirthday,
    required this.daysUntilNextBirthday,
    required this.isBirthdayToday,
    required this.nextBirthdayAge,
  });

  final int years;
  final int months;
  final int days;
  final int totalDays;
  final int totalWeeks;
  final DateTime nextBirthday;
  final int daysUntilNextBirthday;
  final bool isBirthdayToday;
  final int nextBirthdayAge;

  int get totalMonths => years * 12 + months;
}

bool _isLeapYear(int year) =>
    (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;

int _daysInMonth(int year, int month) {
  const lengths = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
  if (month == 2 && _isLeapYear(year)) return 29;
  return lengths[month - 1];
}

DateTime _dateOnly(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);

DateTime _addMonthsClamped(DateTime date, int months) {
  final total = date.year * 12 + (date.month - 1) + months;
  final year = total ~/ 12;
  final month = total % 12 + 1;
  final day = date.day > _daysInMonth(year, month)
      ? _daysInMonth(year, month)
      : date.day;
  return DateTime.utc(year, month, day);
}

/// Parses a `YYYY-MM-DD` (or `YYYY/MM/DD`) date into a UTC date-only value.
DateTime parseIsoDate(String input) {
  final trimmed = input.trim();
  final match = RegExp(
    r'^(\d{4})[-/](\d{1,2})[-/](\d{1,2})$',
  ).firstMatch(trimmed);
  if (match == null) {
    throw const FormatException('Use the format YYYY-MM-DD.');
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  if (year < 1 || year > 9999 || month < 1 || month > 12) {
    throw FormatException('Invalid date "$trimmed".');
  }
  if (day < 1 || day > _daysInMonth(year, month)) {
    throw FormatException('Invalid date "$trimmed".');
  }
  return DateTime.utc(year, month, day);
}

/// Formats a date as `YYYY-MM-DD`.
String formatIsoDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

/// Computes calendar age and next-birthday details for a birth date.
AgeResult calculateAge(DateTime birthDate, {DateTime? asOf}) {
  final birth = _dateOnly(birthDate);
  final reference = _dateOnly(asOf ?? DateTime.now());
  if (reference.isBefore(birth)) {
    throw ArgumentError('Reference date cannot be before the birth date.');
  }
  var totalMonths =
      (reference.year - birth.year) * 12 + (reference.month - birth.month);
  var anchor = _addMonthsClamped(birth, totalMonths);
  while (anchor.isAfter(reference) && totalMonths > 0) {
    totalMonths--;
    anchor = _addMonthsClamped(birth, totalMonths);
  }
  final years = totalMonths ~/ 12;
  final months = totalMonths % 12;
  final days = reference.difference(anchor).inDays;
  final totalDays = reference.difference(birth).inDays;

  DateTime birthdayInYear(int year) {
    final day = birth.day > _daysInMonth(year, birth.month)
        ? _daysInMonth(year, birth.month)
        : birth.day;
    return DateTime.utc(year, birth.month, day);
  }

  final thisYearBirthday = birthdayInYear(reference.year);
  final DateTime nextBirthday;
  if (thisYearBirthday.isBefore(reference)) {
    nextBirthday = birthdayInYear(reference.year + 1);
  } else {
    nextBirthday = thisYearBirthday;
  }
  final daysUntil = nextBirthday.difference(reference).inDays;
  return AgeResult(
    years: years,
    months: months,
    days: days,
    totalDays: totalDays,
    totalWeeks: totalDays ~/ 7,
    nextBirthday: nextBirthday,
    daysUntilNextBirthday: daysUntil,
    isBirthdayToday: daysUntil == 0,
    nextBirthdayAge: nextBirthday.year - birth.year,
  );
}

String formatAgeResult(AgeResult result) =>
    '${result.years} years, ${result.months} months, ${result.days} days';

String _ageReport(AgeResult result) {
  final buffer = StringBuffer()
    ..writeln(formatAgeResult(result))
    ..writeln('Total days: ${result.totalDays}')
    ..writeln(
      'Total weeks: ${result.totalWeeks} weeks ${result.totalDays % 7} days',
    )
    ..writeln('Total months: ${result.totalMonths}');
  if (result.isBirthdayToday) {
    buffer.writeln(
      'Next birthday: Today (${formatIsoDate(result.nextBirthday)})',
    );
  } else {
    buffer.writeln(
      'Next birthday: ${formatIsoDate(result.nextBirthday)} (in ${result.daysUntilNextBirthday} day(s))',
    );
  }
  buffer.writeln('Turning: ${result.nextBirthdayAge} years old');
  return buffer.toString().trimRight();
}

class AgeCalculatorScreen extends StatefulWidget {
  const AgeCalculatorScreen({super.key});

  @override
  State<AgeCalculatorScreen> createState() => _AgeCalculatorScreenState();
}

class _AgeCalculatorScreenState extends State<AgeCalculatorScreen> {
  final _birthController = TextEditingController(text: '2000-01-01');
  final _asOfController = TextEditingController(
    text: formatIsoDate(DateTime.now()),
  );

  @override
  void dispose() {
    _birthController.dispose();
    _asOfController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    AgeResult? result;
    var error = '';
    final birthText = _birthController.text.trim();
    final asOfText = _asOfController.text.trim();
    if (birthText.isNotEmpty) {
      try {
        final birth = parseIsoDate(birthText);
        final asOf = asOfText.isEmpty ? null : parseIsoDate(asOfText);
        result = calculateAge(birth, asOf: asOf);
      } on FormatException catch (exception) {
        error = exception.message;
      } on ArgumentError catch (exception) {
        error = '${exception.message}';
      }
    }
    final report = result == null ? '' : _ageReport(result);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Age Calculator'),
        actions: [
          if (report.isNotEmpty) CopyButton(text: report, label: 'Copy age'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _birthController,
                    keyboardType: TextInputType.datetime,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Birth date (YYYY-MM-DD)',
                      hintText: '1990-05-15',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _asOfController,
                    keyboardType: TextInputType.datetime,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'As of date (YYYY-MM-DD)',
                      helperText: 'Leave blank to use today',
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
                  else if (result != null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Age',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            SelectableText(
                              formatAgeResult(result),
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _detailRow(
                              theme,
                              'Total days',
                              '${result.totalDays}',
                            ),
                            _detailRow(
                              theme,
                              'Total weeks',
                              '${result.totalWeeks} weeks ${result.totalDays % 7} days',
                            ),
                            _detailRow(
                              theme,
                              'Total months',
                              '${result.totalMonths}',
                            ),
                            _detailRow(
                              theme,
                              'Next birthday',
                              result.isBirthdayToday
                                  ? 'Today (${formatIsoDate(result.nextBirthday)})'
                                  : '${formatIsoDate(result.nextBirthday)} (in ${result.daysUntilNextBirthday} day(s))',
                            ),
                            _detailRow(
                              theme,
                              'Turning',
                              '${result.nextBirthdayAge} years old',
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Text(
                      'Enter a birth date in YYYY-MM-DD format.',
                      style: theme.textTheme.bodyMedium,
                    ),
                ],
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              if (error.isNotEmpty) 'Invalid date',
              if (result != null) formatAgeResult(result),
              if (result != null) '${result.totalDays} days',
            ],
          ),
        ],
      ),
    );
  }

  Widget _detailRow(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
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
