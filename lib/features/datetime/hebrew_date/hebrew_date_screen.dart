import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _hebrewMonthNames = <String>[
  'Tishri',
  'Heshvan',
  'Kislev',
  'Tevet',
  'Shevat',
  'Adar I',
  'Adar II',
  'Nisan',
  'Iyar',
  'Sivan',
  'Tammuz',
  'Av',
  'Elul',
];

void _validateHebrewYear(int year) {
  if (year < 1 || year > 20000) {
    throw ArgumentError('Hebrew year must be between 1 and 20000.');
  }
}

bool isHebrewLeapYear(int year) {
  _validateHebrewYear(year);
  return (year * 7 + 1) % 19 < 7;
}

int hebrewMonthsInYear(int year) => isHebrewLeapYear(year) ? 13 : 12;

bool _isHebrewLeapYearUnchecked(int year) => (year * 7 + 1) % 19 < 7;

int _hebrewElapsedDays(int year) {
  final monthsElapsed =
      235 * ((year - 1) ~/ 19) +
      12 * ((year - 1) % 19) +
      (7 * ((year - 1) % 19) + 1) ~/ 19;
  final parts = 204 + 793 * (monthsElapsed % 1080);
  final hours =
      5 + 12 * monthsElapsed + 793 * (monthsElapsed ~/ 1080) + parts ~/ 1080;
  var day = 1 + 29 * monthsElapsed + hours ~/ 24;
  final partsInDay = 1080 * (hours % 24) + parts % 1080;
  if (partsInDay >= 19440 ||
      (day % 7 == 2 &&
          partsInDay >= 9924 &&
          !_isHebrewLeapYearUnchecked(year)) ||
      (day % 7 == 1 &&
          partsInDay >= 16789 &&
          _isHebrewLeapYearUnchecked(year - 1))) {
    day++;
  }
  if (day % 7 == 0 || day % 7 == 3 || day % 7 == 5) {
    day++;
  }
  return day;
}

int _hebrewNewYearFixed(int year) => _hebrewElapsedDays(year) - 1373428;

int hebrewYearLength(int year) {
  _validateHebrewYear(year);
  return _hebrewElapsedDays(year + 1) - _hebrewElapsedDays(year);
}

int hebrewDaysInMonth(int year, int month) {
  _validateHebrewYear(year);
  if (month < 1 || month > 13) {
    throw ArgumentError('Hebrew month must be between 1 and 13.');
  }
  final leap = isHebrewLeapYear(year);
  if (!leap && month == 7) return 0;
  final yearLength = hebrewYearLength(year);
  switch (month) {
    case 1:
      return 30;
    case 2:
      return yearLength % 10 == 5 ? 30 : 29;
    case 3:
      return yearLength == 353 || yearLength == 383 ? 29 : 30;
    case 4:
      return 29;
    case 5:
      return 30;
    case 6:
      return leap ? 30 : 29;
    case 7:
      return 29;
    case 8:
      return 30;
    case 9:
      return 29;
    case 10:
      return 30;
    case 11:
      return 29;
    case 12:
      return 30;
    default:
      return 29;
  }
}

String hebrewMonthName(int year, int month) {
  _validateHebrewYear(year);
  if (month < 1 || month > 13) {
    throw ArgumentError('Hebrew month must be between 1 and 13.');
  }
  final leap = isHebrewLeapYear(year);
  if (!leap && month == 7) {
    throw ArgumentError('Adar II only exists in Hebrew leap years.');
  }
  if (!leap && month == 6) return 'Adar';
  return _hebrewMonthNames[month - 1];
}

class HebrewDate {
  const HebrewDate({
    required this.year,
    required this.month,
    required this.day,
  });

  final int year;
  final int month;
  final int day;

  String get monthName => hebrewMonthName(year, month);
  bool get isLeapYear => isHebrewLeapYear(year);

  String get isoDate =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';

  @override
  String toString() => '$day $monthName $year';
}

class HebrewGregorianDate {
  const HebrewGregorianDate({
    required this.year,
    required this.month,
    required this.day,
  });

  final int year;
  final int month;
  final int day;

  String get isoDate =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';

  @override
  String toString() => isoDate;
}

bool _isGregorianLeapYear(int year) =>
    year % 4 == 0 && (year % 100 != 0 || year % 400 == 0);

int _gregorianMonthLength(int year, int month) {
  switch (month) {
    case 2:
      return _isGregorianLeapYear(year) ? 29 : 28;
    case 4:
    case 6:
    case 9:
    case 11:
      return 30;
    default:
      return 31;
  }
}

bool _isValidGregorianDate(int year, int month, int day) {
  if (year < 1 || year > 9999 || month < 1 || month > 12) return false;
  return day >= 1 && day <= _gregorianMonthLength(year, month);
}

int _fixedFromGregorian(int year, int month, int day) {
  final adjustedYear = month <= 2 ? year - 1 : year;
  final era = (adjustedYear >= 0 ? adjustedYear : adjustedYear - 399) ~/ 400;
  final yearOfEra = adjustedYear - era * 400;
  final monthPrime = (month + 9) % 12;
  final dayOfYear = (153 * monthPrime + 2) ~/ 5 + day - 1;
  final dayOfEra =
      yearOfEra * 365 + yearOfEra ~/ 4 - yearOfEra ~/ 100 + dayOfYear;
  return era * 146097 + dayOfEra - 305;
}

HebrewGregorianDate _gregorianFromFixed(int fixed) {
  final z = fixed - 719163 + 719468;
  final era = (z >= 0 ? z : z - 146096) ~/ 146097;
  final dayOfEra = z - era * 146097;
  final yearOfEra =
      (dayOfEra - dayOfEra ~/ 1460 + dayOfEra ~/ 36524 - dayOfEra ~/ 146096) ~/
      365;
  var year = yearOfEra + era * 400;
  final dayOfYear =
      dayOfEra - (365 * yearOfEra + yearOfEra ~/ 4 - yearOfEra ~/ 100);
  final monthPrime = (5 * dayOfYear + 2) ~/ 153;
  final day = dayOfYear - (153 * monthPrime + 2) ~/ 5 + 1;
  final month = monthPrime < 10 ? monthPrime + 3 : monthPrime - 9;
  if (month <= 2) year++;
  return HebrewGregorianDate(year: year, month: month, day: day);
}

int _hebrewYearFromFixed(int fixed) {
  var low = 1;
  var high = 20000;
  var result = 1;
  while (low <= high) {
    final middle = (low + high) ~/ 2;
    if (_hebrewNewYearFixed(middle) <= fixed) {
      result = middle;
      low = middle + 1;
    } else {
      high = middle - 1;
    }
  }
  return result;
}

int hebrewToFixed(int year, int month, int day) {
  _validateHebrewYear(year);
  final leap = isHebrewLeapYear(year);
  if (month < 1 || month > 13) {
    throw const FormatException('Hebrew month must be between 1 and 13.');
  }
  if (!leap && month == 7) {
    throw const FormatException('Adar II only exists in Hebrew leap years.');
  }
  final monthLength = hebrewDaysInMonth(year, month);
  if (day < 1 || day > monthLength) {
    throw FormatException(
      'Day must be between 1 and $monthLength for ${hebrewMonthName(year, month)} $year.',
    );
  }
  var fixed = _hebrewNewYearFixed(year);
  for (var previous = 1; previous < month; previous++) {
    fixed += hebrewDaysInMonth(year, previous);
  }
  return fixed + day - 1;
}

/// Converts a Gregorian date to its Hebrew calendar equivalent.
HebrewDate gregorianToHebrew(int year, int month, int day) {
  if (!_isValidGregorianDate(year, month, day)) {
    throw const FormatException('Invalid Gregorian date.');
  }
  final fixed = _fixedFromGregorian(year, month, day);
  final hebrewYear = _hebrewYearFromFixed(fixed);
  var remaining = fixed - _hebrewNewYearFixed(hebrewYear);
  for (var hebrewMonth = 1; hebrewMonth <= 13; hebrewMonth++) {
    final days = hebrewDaysInMonth(hebrewYear, hebrewMonth);
    if (days == 0) continue;
    if (remaining < days) {
      return HebrewDate(
        year: hebrewYear,
        month: hebrewMonth,
        day: remaining + 1,
      );
    }
    remaining -= days;
  }
  throw StateError('Could not resolve Hebrew date.');
}

/// Converts a Hebrew calendar date to its Gregorian equivalent.
HebrewGregorianDate hebrewToGregorian(int year, int month, int day) {
  final fixed = hebrewToFixed(year, month, day);
  final date = _gregorianFromFixed(fixed);
  if (date.year < 1 || date.year > 9999) {
    throw const FormatException(
      'Gregorian result is outside the supported range 0001-9999.',
    );
  }
  return date;
}

String _formatHebrewIso(HebrewDate date) => date.isoDate;

({int year, int month, int day}) _parseGregorianInput(String input) {
  final trimmed = input.trim();
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(trimmed);
  if (match == null) {
    throw FormatException('Expected date in yyyy-mm-dd format, got "$input".');
  }
  return (
    year: int.parse(match.group(1)!),
    month: int.parse(match.group(2)!),
    day: int.parse(match.group(3)!),
  );
}

const _uiHebrewMonths = <String, String>{
  '1': 'Tishri',
  '2': 'Heshvan',
  '3': 'Kislev',
  '4': 'Tevet',
  '5': 'Shevat',
  '6': 'Adar / Adar I',
  '7': 'Adar II (leap only)',
  '8': 'Nisan',
  '9': 'Iyar',
  '10': 'Sivan',
  '11': 'Tammuz',
  '12': 'Av',
  '13': 'Elul',
};

class HebrewDateConverterScreen extends StatefulWidget {
  const HebrewDateConverterScreen({super.key});

  @override
  State<HebrewDateConverterScreen> createState() =>
      _HebrewDateConverterScreenState();
}

class _HebrewDateConverterScreenState extends State<HebrewDateConverterScreen> {
  final _gregorianController = TextEditingController(text: '2024-04-23');
  final _hebrewYearController = TextEditingController(text: '5784');
  final _hebrewDayController = TextEditingController(text: '15');
  String _hebrewMonth = '8';
  bool _gregorianToHebrew = true;

  @override
  void dispose() {
    _gregorianController.dispose();
    _hebrewYearController.dispose();
    _hebrewDayController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    HebrewDate? hebrewDate;
    HebrewGregorianDate? gregorianDate;
    var error = '';
    if (_gregorianToHebrew) {
      try {
        final parsed = _parseGregorianInput(_gregorianController.text);
        hebrewDate = gregorianToHebrew(parsed.year, parsed.month, parsed.day);
      } on FormatException catch (caught) {
        error = caught.message;
      }
    } else {
      try {
        final year = int.tryParse(_hebrewYearController.text.trim());
        final day = int.tryParse(_hebrewDayController.text.trim());
        final month = int.tryParse(_hebrewMonth);
        if (year == null || month == null || day == null) {
          throw const FormatException(
            'Hebrew year and day must be whole numbers.',
          );
        }
        gregorianDate = hebrewToGregorian(year, month, day);
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Hebrew Date Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert dates between the Gregorian calendar and the Hebrew '
            'calendar, including leap months and month lengths.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Gregorian → Hebrew')),
              ButtonSegment(value: false, label: Text('Hebrew → Gregorian')),
            ],
            selected: {_gregorianToHebrew},
            onSelectionChanged: (selection) =>
                setState(() => _gregorianToHebrew = selection.first),
          ),
          const SizedBox(height: 12),
          if (_gregorianToHebrew)
            TextField(
              controller: _gregorianController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Gregorian date',
                hintText: 'yyyy-mm-dd',
                border: OutlineInputBorder(),
              ),
            )
          else ...[
            TextField(
              controller: _hebrewYearController,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Hebrew year',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _hebrewMonth,
              decoration: const InputDecoration(
                labelText: 'Hebrew month',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final entry in _uiHebrewMonths.entries)
                  DropdownMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              onChanged: (value) => setState(() => _hebrewMonth = value ?? '8'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _hebrewDayController,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Hebrew day',
                border: OutlineInputBorder(),
              ),
            ),
          ],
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
                          _gregorianToHebrew ? 'Hebrew date' : 'Gregorian date',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (hebrewDate != null)
                        CopyButton(text: _formatHebrewIso(hebrewDate)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (hebrewDate != null) ...[
                    SelectableText(
                      hebrewDate.toString(),
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text('Hebrew calendar: ${hebrewDate.isoDate}'),
                    Text(
                      hebrewDate.isLeapYear
                          ? 'Hebrew leap year (13 months)'
                          : 'Common Hebrew year (12 months)',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                  if (gregorianDate != null) ...[
                    SelectableText(
                      gregorianDate.isoDate,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Hebrew input: '
                      '${int.parse(_hebrewDayController.text.trim())} '
                      '${_uiHebrewMonths[_hebrewMonth]} '
                      '${_hebrewYearController.text.trim()}',
                    ),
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
