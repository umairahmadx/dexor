import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

void _validateEasterYear(int year) {
  if (year < 1583 || year > 4099) {
    throw ArgumentError('Year must be between 1583 and 4099.');
  }
}

/// Computes Western (Gregorian) Easter Sunday for a year.
DateTime westernEasterDate(int year) {
  _validateEasterYear(year);
  final a = year % 19;
  final b = year ~/ 100;
  final c = year % 100;
  final d = b ~/ 4;
  final e = b % 4;
  final f = (b + 8) ~/ 25;
  final g = (b - f + 1) ~/ 3;
  final h = (19 * a + b - d - g + 15) % 30;
  final i = c ~/ 4;
  final k = c % 4;
  final l = (32 + 2 * e + 2 * i - h - k) % 7;
  final m = (a + 11 * h + 22 * l) ~/ 451;
  final total = h + l - 7 * m + 114;
  final month = total ~/ 31;
  final day = (total % 31) + 1;
  return DateTime.utc(year, month, day);
}

({int year, int month, int day}) _julianToGregorian(
  int year,
  int month,
  int day,
) {
  final a = (14 - month) ~/ 12;
  final y = year + 4800 - a;
  final m = month + 12 * a - 3;
  final jdn = day + (153 * m + 2) ~/ 5 + 365 * y + y ~/ 4 - 32083;
  final a2 = jdn + 32044;
  final b = (4 * a2 + 3) ~/ 146097;
  final c = a2 - (146097 * b) ~/ 4;
  final d = (4 * c + 3) ~/ 1461;
  final e = c - (1461 * d) ~/ 4;
  final m2 = (5 * e + 2) ~/ 153;
  final outDay = e - (153 * m2 + 2) ~/ 5 + 1;
  final outMonth = m2 + 3 - 12 * (m2 ~/ 10);
  final outYear = 100 * b + d - 4800 + m2 ~/ 10;
  return (year: outYear, month: outMonth, day: outDay);
}

/// Computes Orthodox Easter Sunday and converts it to the Gregorian calendar.
DateTime orthodoxEasterDate(int year) {
  _validateEasterYear(year);
  final a = year % 4;
  final b = year % 7;
  final c = year % 19;
  final d = (19 * c + 15) % 30;
  final e = (2 * a + 4 * b - d + 34) % 7;
  final total = d + e + 114;
  final julianMonth = total ~/ 31;
  final julianDay = (total % 31) + 1;
  final gregorian = _julianToGregorian(year, julianMonth, julianDay);
  return DateTime.utc(gregorian.year, gregorian.month, gregorian.day);
}

class EasterDates {
  const EasterDates({required this.western, required this.orthodox});

  final DateTime western;
  final DateTime orthodox;
}

EasterDates calculateEasterDates(int year) {
  return EasterDates(
    western: westernEasterDate(year),
    orthodox: orthodoxEasterDate(year),
  );
}

String formatEasterDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

class EasterDateScreen extends StatefulWidget {
  const EasterDateScreen({super.key});

  @override
  State<EasterDateScreen> createState() => _EasterDateScreenState();
}

class _EasterDateScreenState extends State<EasterDateScreen> {
  final _yearController = TextEditingController(text: '2024');

  @override
  void dispose() {
    _yearController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    EasterDates? dates;
    var error = '';
    try {
      final year = int.tryParse(_yearController.text.trim());
      if (year == null) {
        throw const FormatException('Year must be a whole number.');
      }
      dates = calculateEasterDates(year);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final westernText = dates == null ? '' : formatEasterDate(dates.western);
    final orthodoxText = dates == null ? '' : formatEasterDate(dates.orthodox);
    return Scaffold(
      appBar: AppBar(title: const Text('Easter Date Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Calculate Western Gregorian and Orthodox Easter Sunday dates for '
            'any year from 1583 to 4099.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _yearController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Year',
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
                          'Easter dates',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (dates != null)
                        CopyButton(
                          text:
                              'Western Easter: $westernText\n'
                              'Orthodox Easter: $orthodoxText',
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (dates != null) ...[
                    _EasterDateRow(label: 'Western Easter', value: westernText),
                    _EasterDateRow(
                      label: 'Orthodox Easter',
                      value: orthodoxText,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Orthodox dates are converted from the Julian calendar to '
                      'the Gregorian calendar.',
                      style: theme.textTheme.bodySmall,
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

class _EasterDateRow extends StatelessWidget {
  const _EasterDateRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 136,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
        ],
      ),
    );
  }
}
