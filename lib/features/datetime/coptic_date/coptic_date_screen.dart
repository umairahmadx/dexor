import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const List<String> copticMonthNames = [
  'Thout',
  'Paopi',
  'Hathor',
  'Koiak',
  'Tobi',
  'Meshir',
  'Paremhat',
  'Paremoude',
  'Pashons',
  'Paoni',
  'Epip',
  'Mesori',
  'Pi Kogi Enavot',
];

class CopticDate {
  const CopticDate({
    required this.year,
    required this.month,
    required this.day,
  });

  final int year;
  final int month;
  final int day;

  bool get isLeapYear => isCopticLeapYear(year);
  String get monthName => copticMonthNames[month - 1];
  String get iso =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';
}

bool isCopticLeapYear(int year) {
  if (year < 1) {
    throw ArgumentError('Coptic year must be a positive integer.');
  }
  return year % 4 == 3;
}

int daysInCopticMonth(int year, int month) {
  if (year < 1) {
    throw ArgumentError('Coptic year must be a positive integer.');
  }
  if (month < 1 || month > 13) {
    throw ArgumentError('Coptic month must be between 1 and 13.');
  }
  if (month == 13) return isCopticLeapYear(year) ? 6 : 5;
  return 30;
}

String formatGregorianIsoDate(DateTime date) {
  return '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

String formatCopticDate(CopticDate date) {
  return '${date.day} ${date.monthName} ${date.year}';
}

/// Converts a proleptic Gregorian calendar date to a Coptic date.
CopticDate gregorianToCoptic(int year, int month, int day) {
  if (year < 284 || year > 9999) {
    throw const FormatException('Gregorian year must be between 284 and 9999.');
  }
  final date = DateTime.utc(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    throw FormatException('Invalid Gregorian date: $year-$month-$day.');
  }
  final epoch = DateTime.utc(284, 8, 29);
  if (date.isBefore(epoch)) {
    throw const FormatException(
      'Gregorian date must be on or after 284-08-29.',
    );
  }
  final days = date.difference(epoch).inDays;
  var copticYear = (days * 4) ~/ 1461 + 1;
  int startOf(int value) => 365 * (value - 1) + value ~/ 4;
  while (startOf(copticYear) > days) {
    copticYear--;
  }
  while (startOf(copticYear + 1) <= days) {
    copticYear++;
  }
  final dayOfYear = days - startOf(copticYear);
  final copticMonth = dayOfYear ~/ 30 + 1;
  final copticDay = dayOfYear % 30 + 1;
  return CopticDate(year: copticYear, month: copticMonth, day: copticDay);
}

/// Converts a Coptic date to a proleptic Gregorian UTC date.
DateTime copticToGregorian(CopticDate date) {
  if (date.year < 1 || date.year > 9999) {
    throw const FormatException('Coptic year must be between 1 and 9999.');
  }
  if (date.month < 1 || date.month > 13) {
    throw const FormatException('Coptic month must be between 1 and 13.');
  }
  final maxDay = date.month == 13 ? (isCopticLeapYear(date.year) ? 6 : 5) : 30;
  if (date.day < 1 || date.day > maxDay) {
    throw FormatException(
      'Invalid day ${date.day} for Coptic month ${date.month} '
      'in year ${date.year}.',
    );
  }
  final days =
      365 * (date.year - 1) +
      date.year ~/ 4 +
      30 * (date.month - 1) +
      (date.day - 1);
  final result = DateTime.utc(284, 8, 29).add(Duration(days: days));
  if (result.year > 9999) {
    throw const FormatException(
      'Coptic date is outside the supported Gregorian range.',
    );
  }
  return DateTime.utc(result.year, result.month, result.day);
}

class CopticDateConverterScreen extends StatefulWidget {
  const CopticDateConverterScreen({super.key});

  @override
  State<CopticDateConverterScreen> createState() =>
      _CopticDateConverterScreenState();
}

class _CopticDateConverterScreenState extends State<CopticDateConverterScreen> {
  final _controller = TextEditingController(text: '2024-09-11');
  String _mode = 'gregorian';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _switchMode(String mode) {
    if (mode == _mode) return;
    setState(() {
      _mode = mode;
      _controller.text = mode == 'gregorian' ? '2024-09-11' : '1741-01-01';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    CopticDate? coptic;
    DateTime? gregorian;
    var output = '';
    var error = '';
    final raw = _controller.text.trim();
    if (raw.isNotEmpty) {
      try {
        if (_mode == 'gregorian') {
          final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(raw);
          if (match == null) {
            throw const FormatException(
              'Enter a Gregorian date as YYYY-MM-DD.',
            );
          }
          final year = int.parse(match.group(1)!);
          final month = int.parse(match.group(2)!);
          final day = int.parse(match.group(3)!);
          coptic = gregorianToCoptic(year, month, day);
          gregorian = DateTime.utc(year, month, day);
          output = '${formatCopticDate(coptic)} (${coptic.iso})';
        } else {
          final match = RegExp(
            r'^(\d{1,4})-(\d{1,2})-(\d{1,2})$',
          ).firstMatch(raw);
          if (match == null) {
            throw const FormatException('Enter a Coptic date as YYYY-MM-DD.');
          }
          coptic = CopticDate(
            year: int.parse(match.group(1)!),
            month: int.parse(match.group(2)!),
            day: int.parse(match.group(3)!),
          );
          gregorian = copticToGregorian(coptic);
          output = formatGregorianIsoDate(gregorian);
        }
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    final copticValue = coptic;
    final gregorianValue = gregorian;
    return Scaffold(
      appBar: AppBar(title: const Text('Coptic Date Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert dates between the Gregorian calendar and the Coptic '
            'calendar with month names, leap years, and 13th epagomenal days.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'gregorian',
                label: Text('Gregorian → Coptic'),
              ),
              ButtonSegment(value: 'coptic', label: Text('Coptic → Gregorian')),
            ],
            selected: {_mode},
            onSelectionChanged: (selection) => _switchMode(selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: _mode == 'gregorian'
                  ? 'Gregorian date (YYYY-MM-DD)'
                  : 'Coptic date (YYYY-MM-DD)',
              helperText: _mode == 'gregorian'
                  ? 'Example: 2024-09-11.'
                  : 'Coptic year-month-day, e.g. 1741-01-01.',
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
                          'Date conversion',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (copticValue != null && gregorianValue != null) ...[
                    _detailRow(
                      theme,
                      'Coptic date',
                      formatCopticDate(copticValue),
                    ),
                    _detailRow(theme, 'Coptic ISO', copticValue.iso),
                    _detailRow(
                      theme,
                      'Gregorian date',
                      formatGregorianIsoDate(gregorianValue),
                    ),
                    _detailRow(
                      theme,
                      'Coptic month',
                      '${copticValue.monthName} (${copticValue.month}/13)',
                    ),
                    _detailRow(
                      theme,
                      'Coptic leap year',
                      copticValue.isLeapYear ? 'Yes' : 'No',
                    ),
                  ] else
                    Text(
                      'Enter a date to convert.',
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

  Widget _detailRow(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 145,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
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
