import 'package:flutter/material.dart';

class JapaneseEra {
  const JapaneseEra({
    required this.name,
    required this.symbol,
    required this.kanji,
    required this.start,
  });

  final String name;
  final String symbol;
  final String kanji;
  final DateTime start;
}

final List<JapaneseEra> japaneseEras = [
  JapaneseEra(
    name: 'Meiji',
    symbol: 'M',
    kanji: '明治',
    start: DateTime.utc(1868, 9, 8),
  ),
  JapaneseEra(
    name: 'Taisho',
    symbol: 'T',
    kanji: '大正',
    start: DateTime.utc(1912, 7, 30),
  ),
  JapaneseEra(
    name: 'Showa',
    symbol: 'S',
    kanji: '昭和',
    start: DateTime.utc(1926, 12, 25),
  ),
  JapaneseEra(
    name: 'Heisei',
    symbol: 'H',
    kanji: '平成',
    start: DateTime.utc(1989, 1, 8),
  ),
  JapaneseEra(
    name: 'Reiwa',
    symbol: 'R',
    kanji: '令和',
    start: DateTime.utc(2019, 5, 1),
  ),
];

JapaneseEra? findJapaneseEra(String token) {
  final normalized = token.trim();
  if (normalized.isEmpty) return null;
  final upper = normalized.toUpperCase();
  for (final era in japaneseEras) {
    if (normalized == era.kanji ||
        upper == era.name.toUpperCase() ||
        upper == era.symbol) {
      return era;
    }
  }
  return null;
}

class JapaneseEraDate {
  const JapaneseEraDate({
    required this.era,
    required this.year,
    required this.month,
    required this.day,
  });

  final JapaneseEra era;
  final int year;
  final int month;
  final int day;

  DateTime get gregorian => DateTime.utc(era.start.year + year - 1, month, day);

  String get yearLabel => year == 1 ? '元' : year.toString();

  String get numeric =>
      '$year-${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';

  String get formatted => '${era.name} $yearLabel (${era.kanji}$yearLabel年)';
}

DateTime _dateOnly(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);

DateTime parseJapaneseGregorianDate(String input) {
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

String formatJapaneseGregorianDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Converts a Gregorian date to its Japanese era year.
JapaneseEraDate gregorianToJapaneseEra(DateTime date) {
  final normalized = _dateOnly(date);
  JapaneseEra? selected;
  for (final era in japaneseEras) {
    if (!normalized.isBefore(era.start)) selected = era;
  }
  if (selected == null) {
    throw const FormatException('Date is before the Meiji era (1868-09-08).');
  }
  return JapaneseEraDate(
    era: selected,
    year: normalized.year - selected.start.year + 1,
    month: normalized.month,
    day: normalized.day,
  );
}

/// Converts an era name/symbol and era year to a Gregorian date.
DateTime japaneseEraToGregorian(String eraToken, int year, int month, int day) {
  final era = findJapaneseEra(eraToken);
  if (era == null) {
    throw FormatException('Unknown Japanese era "$eraToken".');
  }
  if (year < 1) {
    throw ArgumentError('Era year must be at least 1.');
  }
  if (month < 1 || month > 12) {
    throw ArgumentError('Month must be between 1 and 12.');
  }
  if (day < 1 || day > 31) {
    throw ArgumentError('Day must be between 1 and 31.');
  }
  final eraIndex = japaneseEras.indexOf(era);
  final gregorianYear = era.start.year + year - 1;
  if (gregorianYear > 9999) {
    throw ArgumentError('Resulting year is outside the supported range.');
  }
  final date = DateTime.utc(gregorianYear, month, day);
  if (date.year != gregorianYear || date.month != month || date.day != day) {
    throw ArgumentError('Invalid Gregorian date for ${era.name} $year.');
  }
  if (date.isBefore(era.start)) {
    throw FormatException(
      'Date is before the start of the ${era.name} era '
      '(${formatJapaneseGregorianDate(era.start)}).',
    );
  }
  if (eraIndex + 1 < japaneseEras.length) {
    final nextStart = japaneseEras[eraIndex + 1].start;
    if (!date.isBefore(nextStart)) {
      throw FormatException(
        'Date is outside the ${era.name} era; '
        '${japaneseEras[eraIndex + 1].name} began on '
        '${formatJapaneseGregorianDate(nextStart)}.',
      );
    }
  }
  return date;
}

/// Parses inputs such as "Reiwa 6-05-01", "R6/5/1", or "令和元年5月1日".
JapaneseEraDate parseJapaneseEraDate(String input) {
  final pattern = RegExp(
    r'^(明治|大正|昭和|平成|令和|Meiji|Taisho|Showa|Heisei|Reiwa|M|T|S|H|R)\s*'
    r'(\d{1,4}|元)\s*[-/.年]\s*(\d{1,2})\s*[-/.月]\s*(\d{1,2})\s*日?$',
    caseSensitive: false,
  );
  final match = pattern.firstMatch(input.trim());
  if (match == null) {
    throw FormatException(
      'Expected Japanese era date like "Reiwa 6-05-01" or "令和元年5月1日".',
    );
  }
  final era = findJapaneseEra(match.group(1)!);
  if (era == null) {
    throw FormatException('Unknown Japanese era "${match.group(1)}".');
  }
  final yearText = match.group(2)!;
  final year = yearText == '元' ? 1 : int.parse(yearText);
  final month = int.parse(match.group(3)!);
  final day = int.parse(match.group(4)!);
  try {
    japaneseEraToGregorian(era.name, year, month, day);
  } on ArgumentError catch (caught) {
    throw FormatException('${caught.message}');
  }
  return JapaneseEraDate(era: era, year: year, month: month, day: day);
}

class JapaneseEraConverterScreen extends StatefulWidget {
  const JapaneseEraConverterScreen({super.key});

  @override
  State<JapaneseEraConverterScreen> createState() =>
      _JapaneseEraConverterScreenState();
}

class _JapaneseEraConverterScreenState
    extends State<JapaneseEraConverterScreen> {
  final _gregorianController = TextEditingController(text: '2019-05-01');
  final _eraController = TextEditingController(text: 'Reiwa 6-05-01');
  bool _gregorianToEra = true;

  @override
  void dispose() {
    _gregorianController.dispose();
    _eraController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var subtitle = '';
    var error = '';
    if (_gregorianToEra) {
      try {
        final date = parseJapaneseGregorianDate(_gregorianController.text);
        final eraDate = gregorianToJapaneseEra(date);
        output = eraDate.formatted;
        subtitle =
            '${eraDate.numeric} (${eraDate.era.name} year ${eraDate.year})';
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    } else {
      try {
        final eraDate = parseJapaneseEraDate(_eraController.text);
        final date = japaneseEraToGregorian(
          eraDate.era.name,
          eraDate.year,
          eraDate.month,
          eraDate.day,
        );
        output = formatJapaneseGregorianDate(date);
        subtitle = eraDate.formatted;
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Japanese Era Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert dates between the Gregorian calendar and Japanese eras '
            '(Meiji, Taisho, Showa, Heisei, Reiwa).',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Gregorian → Era')),
              ButtonSegment(value: false, label: Text('Era → Gregorian')),
            ],
            selected: {_gregorianToEra},
            onSelectionChanged: (selection) =>
                setState(() => _gregorianToEra = selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _gregorianToEra ? _gregorianController : _eraController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: _gregorianToEra
                  ? 'Gregorian date'
                  : 'Japanese era date',
              hintText: _gregorianToEra ? '2019-05-01' : 'Reiwa 6-05-01',
              helperText: _gregorianToEra
                  ? 'Use yyyy-mm-dd format.'
                  : 'e.g. Reiwa 6-05-01, R6/5/1, or 令和元年5月1日',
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
                    _gregorianToEra ? 'Japanese era date' : 'Gregorian date',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SelectableText(output, style: theme.textTheme.headlineSmall),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(subtitle, style: theme.textTheme.bodyMedium),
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
