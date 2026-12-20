import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _monthNames = [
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

const _weekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const _formatTokens = [
  'YYYY',
  'MMMM',
  'MMM',
  'dddd',
  'ddd',
  'SSS',
  'YY',
  'MM',
  'DD',
  'HH',
  'hh',
  'mm',
  'ss',
  'Z',
  'M',
  'D',
  'H',
  'h',
  'm',
  's',
  'A',
  'a',
];

/// Parses ISO 8601, Unix timestamps (s/ms/us), or YYYYMMDD date input.
DateTime parseDateInput(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) {
    throw const FormatException('Enter a date or timestamp.');
  }
  if (RegExp(r'^\d{8}$').hasMatch(trimmed)) {
    final year = int.parse(trimmed.substring(0, 4));
    final month = int.parse(trimmed.substring(4, 6));
    final day = int.parse(trimmed.substring(6, 8));
    final candidate = DateTime(year, month, day);
    if (candidate.year != year ||
        candidate.month != month ||
        candidate.day != day) {
      throw FormatException('Invalid date "$input".');
    }
    return candidate;
  }
  if (RegExp(r'^[+-]?\d+(?:\.\d+)?$').hasMatch(trimmed)) {
    final numeric = double.parse(trimmed);
    if (!numeric.isFinite) {
      throw FormatException('Invalid timestamp "$input".');
    }
    final absolute = numeric.abs();
    final int microseconds;
    if (absolute < 1e11) {
      microseconds = (numeric * 1e6).round();
    } else if (absolute < 1e14) {
      microseconds = (numeric * 1e3).round();
    } else {
      microseconds = numeric.round();
    }
    return DateTime.fromMicrosecondsSinceEpoch(microseconds, isUtc: true);
  }
  final datePrefix = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})(?:[T\s]|$)',
  ).firstMatch(trimmed);
  if (datePrefix != null) {
    final year = int.parse(datePrefix.group(1)!);
    final month = int.parse(datePrefix.group(2)!);
    final day = int.parse(datePrefix.group(3)!);
    final check = DateTime(year, month, day);
    if (check.year != year || check.month != month || check.day != day) {
      throw FormatException('Invalid date "$input".');
    }
  }
  final direct = DateTime.tryParse(trimmed);
  if (direct != null) return direct;
  final spaceMatch = RegExp(
    r'^(\d{4}-\d{2}-\d{2})\s+(.+)$',
  ).firstMatch(trimmed);
  if (spaceMatch != null) {
    final withT = DateTime.tryParse(
      '${spaceMatch.group(1)}T${spaceMatch.group(2)}',
    );
    if (withT != null) return withT;
  }
  throw FormatException(
    'Invalid date "$input". Use ISO 8601, a Unix timestamp, or YYYYMMDD.',
  );
}

String _formatOffset(Duration offset, {required bool colon}) {
  final totalMinutes = offset.inMinutes;
  final sign = totalMinutes < 0 ? '-' : '+';
  final absolute = totalMinutes.abs();
  final hours = (absolute ~/ 60).toString().padLeft(2, '0');
  final minutes = (absolute % 60).toString().padLeft(2, '0');
  return colon ? '$sign$hours:$minutes' : '$sign$hours$minutes';
}

/// Formats [date] using tokens such as YYYY, MM, DD, HH, mm, ss, MMM, ddd.
String formatDateWithPattern(
  DateTime date,
  String pattern, {
  bool utc = false,
}) {
  final value = utc ? date.toUtc() : date;
  final buffer = StringBuffer();
  var index = 0;
  while (index < pattern.length) {
    String? token;
    for (final candidate in _formatTokens) {
      if (pattern.startsWith(candidate, index)) {
        token = candidate;
        break;
      }
    }
    if (token == null) {
      buffer.write(pattern[index]);
      index++;
      continue;
    }
    final year = value.year;
    final month = value.month;
    final day = value.day;
    final hour = value.hour;
    final minute = value.minute;
    final second = value.second;
    final hour12 = hour % 12 == 0 ? 12 : hour % 12;
    final formatted = switch (token) {
      'YYYY' => year.toString().padLeft(4, '0'),
      'YY' => (year % 100).toString().padLeft(2, '0'),
      'MMMM' => _monthNames[month - 1],
      'MMM' => _monthNames[month - 1].substring(0, 3),
      'MM' => month.toString().padLeft(2, '0'),
      'M' => '$month',
      'DD' => day.toString().padLeft(2, '0'),
      'D' => '$day',
      'dddd' => _weekdayNames[value.weekday - 1],
      'ddd' => _weekdayNames[value.weekday - 1].substring(0, 3),
      'HH' => hour.toString().padLeft(2, '0'),
      'H' => '$hour',
      'hh' => hour12.toString().padLeft(2, '0'),
      'h' => '$hour12',
      'mm' => minute.toString().padLeft(2, '0'),
      'm' => '$minute',
      'ss' => second.toString().padLeft(2, '0'),
      's' => '$second',
      'SSS' => value.millisecond.toString().padLeft(3, '0'),
      'A' => hour < 12 ? 'AM' : 'PM',
      'a' => hour < 12 ? 'am' : 'pm',
      'Z' => _formatOffset(value.timeZoneOffset, colon: true),
      _ => token,
    };
    buffer.write(formatted);
    index += token.length;
  }
  return buffer.toString();
}

/// Formats [date] as an RFC 2822 date-time string.
String dateToRfc2822(DateTime date, {bool utc = false}) {
  final value = utc ? date.toUtc() : date;
  final base = formatDateWithPattern(value, 'ddd, DD MMM YYYY HH:mm:ss');
  final offset = _formatOffset(value.timeZoneOffset, colon: false);
  return '$base $offset';
}

class DateFormatterScreen extends StatefulWidget {
  const DateFormatterScreen({super.key});

  @override
  State<DateFormatterScreen> createState() => _DateFormatterScreenState();
}

class _DateFormatterScreenState extends State<DateFormatterScreen> {
  final _inputController = TextEditingController(text: '2024-01-02T03:04:05Z');
  final _patternController = TextEditingController(text: 'YYYY-MM-DD HH:mm:ss');
  DateTime? _parsed;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _parsed = parseDateInput(_inputController.text);
  }

  @override
  void dispose() {
    _inputController.dispose();
    _patternController.dispose();
    super.dispose();
  }

  void _parse() {
    setState(() {
      try {
        _parsed = parseDateInput(_inputController.text);
        _error = '';
      } on FormatException catch (error) {
        _parsed = null;
        _error = error.message;
      }
    });
  }

  String _report(DateTime date) => [
    'ISO 8601 (UTC): ${date.toUtc().toIso8601String()}',
    'ISO 8601 (Local): ${date.toLocal().toIso8601String()}',
    'RFC 2822 (UTC): ${dateToRfc2822(date, utc: true)}',
    'Unix timestamp (s): ${date.toUtc().millisecondsSinceEpoch ~/ 1000}',
    'Unix timestamp (ms): ${date.toUtc().millisecondsSinceEpoch}',
    'Custom output: ${formatDateWithPattern(date, _patternController.text)}',
  ].join('\n');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final parsed = _parsed;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Date Formatter'),
        actions: [
          if (parsed != null)
            CopyButton(text: _report(parsed), label: 'Report'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Parse dates and timestamps, then format them as ISO 8601, RFC '
            '2822, Unix timestamps, or a custom pattern.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _inputController,
            onChanged: (_) => _parse(),
            decoration: const InputDecoration(
              labelText: 'Date input',
              hintText: '2024-01-02T03:04:05Z or 1704164645',
              helperText: 'ISO 8601, Unix timestamp (s/ms/us), or YYYYMMDD',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _patternController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Format pattern',
              helperText:
                  'Tokens: YYYY YY MMMM MMM MM M DD D dddd ddd HH H hh h mm m ss s SSS A a Z',
              border: OutlineInputBorder(),
            ),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
            ),
          ],
          if (parsed != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _DateRow(
                      label: 'ISO 8601 (UTC)',
                      value: parsed.toUtc().toIso8601String(),
                    ),
                    _DateRow(
                      label: 'ISO 8601 (Local)',
                      value: parsed.toLocal().toIso8601String(),
                    ),
                    _DateRow(
                      label: 'RFC 2822 (UTC)',
                      value: dateToRfc2822(parsed, utc: true),
                    ),
                    _DateRow(
                      label: 'Unix timestamp (s)',
                      value: '${parsed.toUtc().millisecondsSinceEpoch ~/ 1000}',
                    ),
                    _DateRow(
                      label: 'Unix timestamp (ms)',
                      value: '${parsed.toUtc().millisecondsSinceEpoch}',
                    ),
                    _DateRow(
                      label: 'Custom output',
                      value: formatDateWithPattern(
                        parsed,
                        _patternController.text,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DateRow extends StatelessWidget {
  const _DateRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 132,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );
  }
}
