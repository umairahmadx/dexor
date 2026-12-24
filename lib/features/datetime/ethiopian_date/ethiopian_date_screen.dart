import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int _minGregorianYear = 1900;
const int _maxGregorianYear = 2100;
const int _minEthiopianYear = 1892;
const int _maxEthiopianYear = 2093;
const int _ethiopianEpochJdn = 1724221;

const List<String> _ethiopianMonthNames = [
  'Meskerem',
  'Tikimt',
  'Hidar',
  'Tahsas',
  'Tir',
  'Yekatit',
  'Megabit',
  'Miazia',
  'Genbot',
  'Sene',
  'Hamle',
  'Nehase',
  'Pagume',
];

/// A date in the Ethiopian calendar (12 months of 30 days plus Pagume).
class EthiopianDate {
  const EthiopianDate(this.year, this.month, this.day);

  final int year;
  final int month;
  final int day;

  String format() => formatEthiopianDate(year, month, day);

  @override
  String toString() => format();

  @override
  bool operator ==(Object other) =>
      other is EthiopianDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);
}

void _validateEthiopianYear(int year) {
  if (year < _minEthiopianYear || year > _maxEthiopianYear) {
    throw ArgumentError(
      'Ethiopian year must be between $_minEthiopianYear and '
      '$_maxEthiopianYear.',
    );
  }
}

/// Returns whether [year] is a leap year in the Ethiopian calendar.
bool isEthiopianLeapYear(int year) {
  _validateEthiopianYear(year);
  return year % 4 == 3;
}

/// Returns the number of days in an Ethiopian month (1-13).
int ethiopianMonthLength(int year, int month) {
  _validateEthiopianYear(year);
  if (month < 1 || month > 13) {
    throw ArgumentError('Ethiopian month must be between 1 and 13.');
  }
  if (month <= 12) return 30;
  return isEthiopianLeapYear(year) ? 6 : 5;
}

/// Returns the English name of an Ethiopian month.
String ethiopianMonthName(int month) {
  if (month < 1 || month > 13) {
    throw ArgumentError('Ethiopian month must be between 1 and 13.');
  }
  return _ethiopianMonthNames[month - 1];
}

/// Formats an Ethiopian date as zero-padded `YYYY-MM-DD`.
String formatEthiopianDate(int year, int month, int day) {
  return '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';
}

int _gregorianToJdn(int year, int month, int day) {
  final a = (14 - month) ~/ 12;
  final y = year + 4800 - a;
  final m = month + 12 * a - 3;
  return day +
      (153 * m + 2) ~/ 5 +
      365 * y +
      y ~/ 4 -
      y ~/ 100 +
      y ~/ 400 -
      32045;
}

(int, int, int) _jdnToGregorian(int jdn) {
  final a = jdn + 32044;
  final b = (4 * a + 3) ~/ 146097;
  final c = a - (146097 * b) ~/ 4;
  final d = (4 * c + 3) ~/ 1461;
  final e = c - (1461 * d) ~/ 4;
  final m = (5 * e + 2) ~/ 153;
  final day = e - (153 * m + 2) ~/ 5 + 1;
  final month = m + 3 - 12 * (m ~/ 10);
  final year = 100 * b + d - 4800 + (m ~/ 10);
  return (year, month, day);
}

int _ethiopianToJdnRaw(int year, int month, int day) {
  return _ethiopianEpochJdn +
      (year - 1) * 365 +
      year ~/ 4 +
      (month - 1) * 30 +
      day -
      1;
}

/// Converts a Gregorian date to the Ethiopian calendar.
EthiopianDate gregorianToEthiopian(DateTime date) {
  if (date.year < _minGregorianYear || date.year > _maxGregorianYear) {
    throw ArgumentError(
      'Gregorian year must be between $_minGregorianYear and '
      '$_maxGregorianYear.',
    );
  }
  final jdn = _gregorianToJdn(date.year, date.month, date.day);
  var year = ((4 * (jdn - _ethiopianEpochJdn)) ~/ 1461) + 1;
  while (_ethiopianToJdnRaw(year, 1, 1) > jdn) {
    year--;
  }
  while (_ethiopianToJdnRaw(year + 1, 1, 1) <= jdn) {
    year++;
  }
  final dayOfYear = jdn - _ethiopianToJdnRaw(year, 1, 1);
  return EthiopianDate(year, dayOfYear ~/ 30 + 1, dayOfYear % 30 + 1);
}

/// Converts an Ethiopian date to a UTC Gregorian [DateTime].
DateTime ethiopianToGregorian(EthiopianDate date) {
  _validateEthiopianYear(date.year);
  if (date.month < 1 || date.month > 13) {
    throw const FormatException('Ethiopian month must be between 1 and 13.');
  }
  if (date.day < 1 || date.day > ethiopianMonthLength(date.year, date.month)) {
    throw const FormatException(
      'Day is out of range for the selected Ethiopian month.',
    );
  }
  final jdn = _ethiopianToJdnRaw(date.year, date.month, date.day);
  final (year, month, day) = _jdnToGregorian(jdn);
  if (year < _minGregorianYear || year > _maxGregorianYear) {
    throw ArgumentError(
      'Ethiopian date falls outside the supported Gregorian range '
      '($_minGregorianYear-$_maxGregorianYear).',
    );
  }
  return DateTime.utc(year, month, day);
}

String _formatGregorianDate(DateTime date) {
  return '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

DateTime _parseGregorianInput(String input) {
  final match = RegExp(
    r'^(\d{4})-(\d{1,2})-(\d{1,2})$',
  ).firstMatch(input.trim());
  if (match == null) {
    throw const FormatException('Enter a Gregorian date as YYYY-MM-DD.');
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  if (month < 1 || month > 12) {
    throw const FormatException('Gregorian month must be between 1 and 12.');
  }
  final date = DateTime.utc(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    throw const FormatException('Invalid Gregorian calendar date.');
  }
  return date;
}

EthiopianDate _parseEthiopianInput(String input) {
  final match = RegExp(
    r'^(\d{4})-(\d{1,2})-(\d{1,2})$',
  ).firstMatch(input.trim());
  if (match == null) {
    throw const FormatException('Enter an Ethiopian date as YYYY-MM-DD.');
  }
  return EthiopianDate(
    int.parse(match.group(1)!),
    int.parse(match.group(2)!),
    int.parse(match.group(3)!),
  );
}

const List<String> _weekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

class EthiopianDateConverterScreen extends StatefulWidget {
  const EthiopianDateConverterScreen({super.key});

  @override
  State<EthiopianDateConverterScreen> createState() =>
      _EthiopianDateConverterScreenState();
}

class _EthiopianDateConverterScreenState
    extends State<EthiopianDateConverterScreen> {
  final _gregorianController = TextEditingController(text: '2023-09-12');
  final _ethiopianController = TextEditingController(text: '2016-01-01');
  bool _toEthiopian = true;

  @override
  void dispose() {
    _gregorianController.dispose();
    _ethiopianController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var details = '';
    var error = '';
    try {
      if (_toEthiopian) {
        final gregorian = _parseGregorianInput(_gregorianController.text);
        final ethiopian = gregorianToEthiopian(gregorian);
        output = ethiopian.format();
        details =
            '${ethiopianMonthName(ethiopian.month)} ${ethiopian.day}, '
            '${ethiopian.year}'
            '${isEthiopianLeapYear(ethiopian.year) ? ' (leap year)' : ''}';
      } else {
        final ethiopian = _parseEthiopianInput(_ethiopianController.text);
        final gregorian = ethiopianToGregorian(ethiopian);
        output = _formatGregorianDate(gregorian);
        details =
            '${_weekdayNames[gregorian.weekday - 1]}\n'
            '${ethiopianMonthName(ethiopian.month)} ${ethiopian.day}, '
            '${ethiopian.year}';
      }
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Ethiopian Date Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert dates between the Gregorian calendar and the Ethiopian '
            'calendar (Meskerem to Pagume) for Gregorian years 1900 to 2100.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Gregorian → Ethiopian')),
              ButtonSegment(value: false, label: Text('Ethiopian → Gregorian')),
            ],
            selected: {_toEthiopian},
            onSelectionChanged: (selection) =>
                setState(() => _toEthiopian = selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _toEthiopian
                ? _gregorianController
                : _ethiopianController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: _toEthiopian
                  ? 'Gregorian date (YYYY-MM-DD)'
                  : 'Ethiopian date (YYYY-MM-DD)',
              border: const OutlineInputBorder(),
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
                          _toEthiopian ? 'Ethiopian date' : 'Gregorian date',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    output,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (details.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(details, style: theme.textTheme.bodySmall),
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
