import 'package:flutter/material.dart';

class HijriDate {
  const HijriDate({required this.year, required this.month, required this.day});

  final int year;
  final int month;
  final int day;

  static const monthNames = [
    'Muharram',
    'Safar',
    "Rabi' al-Awwal",
    "Rabi' al-Thani",
    'Jumada al-Awwal',
    'Jumada al-Thani',
    'Rajab',
    "Sha'ban",
    'Ramadan',
    'Shawwal',
    "Dhu al-Qi'dah",
    'Dhu al-Hijjah',
  ];

  String get monthName => monthNames[month - 1];

  String get numeric =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';

  String get longName => '$day $monthName $year AH';
}

bool isHijriLeapYear(int year) => (14 + 11 * year) % 30 < 11;

int hijriDaysInMonth(int year, int month) {
  if (year < 1 || year > 9999) {
    throw ArgumentError('Hijri year must be between 1 and 9999.');
  }
  if (month < 1 || month > 12) {
    throw ArgumentError('Hijri month must be between 1 and 12.');
  }
  if (month == 12) return isHijriLeapYear(year) ? 30 : 29;
  return month.isOdd ? 30 : 29;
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

DateTime _jdnToGregorian(int jdn) {
  final a = jdn + 32044;
  final b = (4 * a + 3) ~/ 146097;
  final c = a - (146097 * b) ~/ 4;
  final d = (4 * c + 3) ~/ 1461;
  final e = c - (1461 * d) ~/ 4;
  final m = (5 * e + 2) ~/ 153;
  final day = e - (153 * m + 2) ~/ 5 + 1;
  final month = m + 3 - 12 * (m ~/ 10);
  final year = 100 * b + d - 4800 + m ~/ 10;
  return DateTime.utc(year, month, day);
}

int _hijriToJdn(int year, int month, int day) {
  final elapsedMonths = month - 1;
  final monthDays = (59 * elapsedMonths + 1) ~/ 2;
  return day + monthDays + (year - 1) * 354 + (3 + 11 * year) ~/ 30 + 1948439;
}

/// Parses a Gregorian date in yyyy-mm-dd format.
DateTime parseGregorianDate(String input) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(input.trim());
  if (match == null) {
    throw FormatException(
      'Expected Gregorian date in yyyy-mm-dd format, got "$input".',
    );
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final date = DateTime.utc(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    throw FormatException('Invalid Gregorian date "$input".');
  }
  return date;
}

/// Parses a Hijri date in yyyy-mm-dd format, validating month lengths.
HijriDate parseHijriDate(String input) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(input.trim());
  if (match == null) {
    throw FormatException(
      'Expected Hijri date in yyyy-mm-dd format, got "$input".',
    );
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  if (year < 1 || year > 9999) {
    throw const FormatException('Hijri year must be between 0001 and 9999.');
  }
  if (month < 1 || month > 12) {
    throw const FormatException('Hijri month must be between 01 and 12.');
  }
  final maxDay = hijriDaysInMonth(year, month);
  if (day < 1 || day > maxDay) {
    throw FormatException('Invalid day for Hijri month: maximum is $maxDay.');
  }
  return HijriDate(year: year, month: month, day: day);
}

String formatHijriDate(HijriDate date) => date.numeric;

String formatGregorianDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Converts a Gregorian date to the tabular Islamic (Hijri) calendar.
HijriDate gregorianToHijri(DateTime date) {
  final normalized = DateTime.utc(date.year, date.month, date.day);
  if (normalized.isBefore(DateTime.utc(622, 7, 19))) {
    throw const FormatException(
      'Gregorian date is before the Hijri epoch (622-07-19).',
    );
  }
  final jdn = _gregorianToJdn(date.year, date.month, date.day);
  final initial = jdn - 1948440 + 10632;
  final cycle = (initial - 1) ~/ 10631;
  var remainder = initial - 10631 * cycle + 354;
  final yearOffset =
      ((10985 - remainder) ~/ 5316) * ((50 * remainder) ~/ 17719) +
      (remainder ~/ 5670) * ((43 * remainder) ~/ 15238);
  remainder =
      remainder -
      ((30 - yearOffset) ~/ 15) * ((17719 * yearOffset) ~/ 50) -
      (yearOffset ~/ 16) * ((15238 * yearOffset) ~/ 43) +
      29;
  final month = (24 * remainder) ~/ 709;
  final day = remainder - (709 * month) ~/ 24;
  final year = 30 * cycle + yearOffset - 30;
  return HijriDate(year: year, month: month, day: day);
}

/// Converts a tabular Hijri date to a Gregorian date.
DateTime hijriToGregorian(int year, int month, int day) {
  if (year < 1 || year > 9999) {
    throw ArgumentError('Hijri year must be between 1 and 9999.');
  }
  if (month < 1 || month > 12) {
    throw ArgumentError('Hijri month must be between 1 and 12.');
  }
  final maxDay = hijriDaysInMonth(year, month);
  if (day < 1 || day > maxDay) {
    throw ArgumentError('Hijri day must be between 1 and $maxDay.');
  }
  final jdn = _hijriToJdn(year, month, day);
  return _jdnToGregorian(jdn);
}

class HijriDateConverterScreen extends StatefulWidget {
  const HijriDateConverterScreen({super.key});

  @override
  State<HijriDateConverterScreen> createState() =>
      _HijriDateConverterScreenState();
}

class _HijriDateConverterScreenState extends State<HijriDateConverterScreen> {
  final _gregorianController = TextEditingController(text: '2000-01-01');
  final _hijriController = TextEditingController(text: '1420-09-24');
  bool _gregorianToHijri = true;

  @override
  void dispose() {
    _gregorianController.dispose();
    _hijriController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var subtitle = '';
    var error = '';
    if (_gregorianToHijri) {
      try {
        final date = parseGregorianDate(_gregorianController.text);
        final hijri = gregorianToHijri(date);
        output = hijri.numeric;
        subtitle = hijri.longName;
      } on FormatException catch (caught) {
        error = caught.message;
      }
    } else {
      try {
        final hijri = parseHijriDate(_hijriController.text);
        final gregorian = hijriToGregorian(hijri.year, hijri.month, hijri.day);
        output = formatGregorianDate(gregorian);
        subtitle = '${hijri.longName} (tabular Islamic calendar)';
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Hijri Date Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert dates between the Gregorian calendar and the tabular '
            'Islamic (Hijri) calendar.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Gregorian → Hijri')),
              ButtonSegment(value: false, label: Text('Hijri → Gregorian')),
            ],
            selected: {_gregorianToHijri},
            onSelectionChanged: (selection) =>
                setState(() => _gregorianToHijri = selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _gregorianToHijri
                ? _gregorianController
                : _hijriController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: _gregorianToHijri ? 'Gregorian date' : 'Hijri date',
              hintText: _gregorianToHijri ? '2000-01-01' : '1420-09-24',
              helperText: 'Use yyyy-mm-dd format.',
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
                  Text(
                    _gregorianToHijri ? 'Hijri date' : 'Gregorian date',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SelectableText(output, style: theme.textTheme.headlineSmall),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(subtitle, style: theme.textTheme.bodySmall),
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
