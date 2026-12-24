import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int _minGregorianYear = 1800;
const int _maxGregorianYear = 2200;
const int _minJalaliYear = 1178;
const int _maxJalaliYear = 1579;

const List<int> _jalaliBreaks = [
  -61,
  9,
  38,
  199,
  426,
  686,
  756,
  818,
  1111,
  1181,
  1210,
  1635,
  2060,
  2097,
  2192,
  2262,
  2324,
  2394,
  2456,
  3178,
];

const List<String> _jalaliMonthNames = [
  'Farvardin',
  'Ordibehesht',
  'Khordad',
  'Tir',
  'Mordad',
  'Shahrivar',
  'Mehr',
  'Aban',
  'Azar',
  'Dey',
  'Bahman',
  'Esfand',
];

/// A date in the Solar Hijri (Jalali/Persian) calendar.
class JalaliDate {
  const JalaliDate(this.year, this.month, this.day);

  final int year;
  final int month;
  final int day;

  String format() => formatJalaliDate(year, month, day);

  @override
  String toString() => format();

  @override
  bool operator ==(Object other) =>
      other is JalaliDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);
}

class _JalCal {
  const _JalCal(this.leap, this.gy, this.march);

  final int leap;
  final int gy;
  final int march;
}

int _jalDiv(int a, int b) => a ~/ b;

int _jalMod(int a, int b) => a - (a ~/ b) * b;

_JalCal _jalCal(int jy) {
  final bl = _jalaliBreaks.length;
  if (jy < _jalaliBreaks[0] || jy >= _jalaliBreaks[bl - 1]) {
    throw ArgumentError('Jalali year $jy is outside the supported range.');
  }
  final gy = jy + 621;
  var leapJ = -14;
  var jp = _jalaliBreaks[0];
  late int jm;
  late int jump;
  for (var i = 1; i < bl; i++) {
    jm = _jalaliBreaks[i];
    jump = jm - jp;
    if (jy < jm) break;
    leapJ += _jalDiv(jump, 33) * 8 + _jalDiv(_jalMod(jump, 33), 4);
    jp = jm;
  }
  var n = jy - jp;
  leapJ += _jalDiv(n, 33) * 8 + _jalDiv(_jalMod(n, 33) + 3, 4);
  if (_jalMod(jump, 33) == 4 && jump - n == 4) {
    leapJ += 1;
  }
  final leapG = _jalDiv(gy, 4) - _jalDiv((_jalDiv(gy, 100) + 1) * 3, 4) - 150;
  final march = 20 + leapJ - leapG;
  if (jump - n < 6) {
    n = n - jump + _jalDiv(jump + 4, 33) * 33;
  }
  var leap = _jalMod(_jalMod(n + 1, 33) - 1, 4);
  if (leap == -1) leap = 4;
  return _JalCal(leap, gy, march);
}

int _gregorianToJdn(int year, int month, int day) {
  final a = _jalDiv(14 - month, 12);
  final y = year + 4800 - a;
  final m = month + 12 * a - 3;
  return day +
      _jalDiv(153 * m + 2, 5) +
      365 * y +
      _jalDiv(y, 4) -
      _jalDiv(y, 100) +
      _jalDiv(y, 400) -
      32045;
}

(int, int, int) _jdnToGregorian(int jdn) {
  final a = jdn + 32044;
  final b = _jalDiv(4 * a + 3, 146097);
  final c = a - _jalDiv(146097 * b, 4);
  final d = _jalDiv(4 * c + 3, 1461);
  final e = c - _jalDiv(1461 * d, 4);
  final m = _jalDiv(5 * e + 2, 153);
  final day = e - _jalDiv(153 * m + 2, 5) + 1;
  final month = m + 3 - 12 * _jalDiv(m, 10);
  final year = 100 * b + d - 4800 + _jalDiv(m, 10);
  return (year, month, day);
}

int _jalaliToJdn(int jy, int jm, int jd) {
  final r = _jalCal(jy);
  return _gregorianToJdn(r.gy, 3, r.march) +
      (jm - 1) * 31 -
      _jalDiv(jm, 7) * (jm - 7) +
      jd -
      1;
}

void _validateJalaliYear(int year) {
  if (year < _minJalaliYear || year > _maxJalaliYear) {
    throw ArgumentError(
      'Jalali year must be between $_minJalaliYear and $_maxJalaliYear.',
    );
  }
}

/// Returns whether [year] is a leap year in the Jalali calendar.
bool isJalaliLeapYear(int year) {
  _validateJalaliYear(year);
  return _jalCal(year).leap == 0;
}

/// Returns the number of days in a Jalali month (1-12).
int jalaliMonthLength(int year, int month) {
  _validateJalaliYear(year);
  if (month < 1 || month > 12) {
    throw ArgumentError('Jalali month must be between 1 and 12.');
  }
  if (month <= 6) return 31;
  if (month <= 11) return 30;
  return isJalaliLeapYear(year) ? 30 : 29;
}

/// Returns the English transliteration of a Jalali month name.
String jalaliMonthName(int month) {
  if (month < 1 || month > 12) {
    throw ArgumentError('Jalali month must be between 1 and 12.');
  }
  return _jalaliMonthNames[month - 1];
}

/// Formats a Jalali date as zero-padded `YYYY-MM-DD`.
String formatJalaliDate(int year, int month, int day) {
  return '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';
}

/// Converts a Gregorian date to the Jalali calendar.
JalaliDate gregorianToJalali(DateTime date) {
  if (date.year < _minGregorianYear || date.year > _maxGregorianYear) {
    throw ArgumentError(
      'Gregorian year must be between $_minGregorianYear and '
      '$_maxGregorianYear.',
    );
  }
  final jdn = _gregorianToJdn(date.year, date.month, date.day);
  var jy = date.year - 621;
  final r = _jalCal(jy);
  final jdn1f = _jalaliToJdn(jy, 1, 1);
  var k = jdn - jdn1f;
  if (k >= 0) {
    if (k <= 185) {
      return JalaliDate(jy, 1 + _jalDiv(k, 31), _jalMod(k, 31) + 1);
    }
    k -= 186;
  } else {
    k += 179;
    if (r.leap == 1) k += 1;
    jy -= 1;
  }
  return JalaliDate(jy, 7 + _jalDiv(k, 30), _jalMod(k, 30) + 1);
}

/// Converts a Jalali date to a UTC Gregorian [DateTime].
DateTime jalaliToGregorian(JalaliDate date) {
  _validateJalaliYear(date.year);
  if (date.month < 1 || date.month > 12) {
    throw const FormatException('Jalali month must be between 1 and 12.');
  }
  if (date.day < 1 || date.day > jalaliMonthLength(date.year, date.month)) {
    throw const FormatException(
      'Day is out of range for the selected Jalali month.',
    );
  }
  final jdn = _jalaliToJdn(date.year, date.month, date.day);
  final (year, month, day) = _jdnToGregorian(jdn);
  if (year < _minGregorianYear || year > _maxGregorianYear) {
    throw ArgumentError(
      'Jalali date falls outside the supported Gregorian range '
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

JalaliDate _parseJalaliInput(String input) {
  final match = RegExp(
    r'^(\d{4})-(\d{1,2})-(\d{1,2})$',
  ).firstMatch(input.trim());
  if (match == null) {
    throw const FormatException('Enter a Jalali date as YYYY-MM-DD.');
  }
  return JalaliDate(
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

class JalaliDateConverterScreen extends StatefulWidget {
  const JalaliDateConverterScreen({super.key});

  @override
  State<JalaliDateConverterScreen> createState() =>
      _JalaliDateConverterScreenState();
}

class _JalaliDateConverterScreenState extends State<JalaliDateConverterScreen> {
  final _gregorianController = TextEditingController(text: '2024-03-20');
  final _jalaliController = TextEditingController(text: '1403-01-01');
  bool _toJalali = true;

  @override
  void dispose() {
    _gregorianController.dispose();
    _jalaliController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var details = '';
    var error = '';
    try {
      if (_toJalali) {
        final gregorian = _parseGregorianInput(_gregorianController.text);
        final jalali = gregorianToJalali(gregorian);
        output = jalali.format();
        details =
            '${jalaliMonthName(jalali.month)} ${jalali.day}, ${jalali.year}'
            '${isJalaliLeapYear(jalali.year) ? ' (leap year)' : ''}';
      } else {
        final jalali = _parseJalaliInput(_jalaliController.text);
        final gregorian = jalaliToGregorian(jalali);
        output = _formatGregorianDate(gregorian);
        details =
            '${_weekdayNames[gregorian.weekday - 1]}\n'
            '${jalaliMonthName(jalali.month)} ${jalali.day}, ${jalali.year}';
      }
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Jalali Date Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert dates between the Gregorian calendar and the Solar Hijri '
            '(Jalali/Persian) calendar for Gregorian years 1800 to 2200.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Gregorian → Jalali')),
              ButtonSegment(value: false, label: Text('Jalali → Gregorian')),
            ],
            selected: {_toJalali},
            onSelectionChanged: (selection) =>
                setState(() => _toJalali = selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _toJalali ? _gregorianController : _jalaliController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: _toJalali
                  ? 'Gregorian date (YYYY-MM-DD)'
                  : 'Jalali date (YYYY-MM-DD)',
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
                          _toJalali ? 'Jalali date' : 'Gregorian date',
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
