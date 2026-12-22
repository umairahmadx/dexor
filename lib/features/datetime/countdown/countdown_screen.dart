import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

String _twoDigits(int value) => value.toString().padLeft(2, '0');

/// Parses `YYYY-MM-DD` or `YYYY-MM-DD HH:MM[:SS]` (also accepts `T`).
DateTime parseCountdownDateTime(String input) {
  final cleaned = input.trim();
  if (cleaned.isEmpty) {
    throw const FormatException('Enter a date and time.');
  }
  final match = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})(?:[ T](\d{2}):(\d{2})(?::(\d{2}))?)?$',
  ).firstMatch(cleaned);
  if (match == null) {
    throw const FormatException('Use YYYY-MM-DD or YYYY-MM-DD HH:MM:SS.');
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final hour = match.group(4) == null ? 0 : int.parse(match.group(4)!);
  final minute = match.group(5) == null ? 0 : int.parse(match.group(5)!);
  final second = match.group(6) == null ? 0 : int.parse(match.group(6)!);
  if (year < 1 ||
      month < 1 ||
      month > 12 ||
      day < 1 ||
      day > 31 ||
      hour > 23 ||
      minute > 59 ||
      second > 59) {
    throw const FormatException('Invalid date or time value.');
  }
  final date = DateTime(year, month, day, hour, minute, second);
  if (date.year != year || date.month != month || date.day != day) {
    throw const FormatException('Invalid calendar date.');
  }
  return date;
}

String formatCountdownInput(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${_twoDigits(date.month)}-'
    '${_twoDigits(date.day)} ${_twoDigits(date.hour)}:'
    '${_twoDigits(date.minute)}';

class CountdownResult {
  const CountdownResult({
    required this.isPast,
    required this.totalSeconds,
    required this.totalMinutes,
    required this.totalHours,
    required this.totalDays,
    required this.weeks,
    required this.remainingDays,
    required this.hours,
    required this.minutes,
    required this.seconds,
  });

  final bool isPast;
  final int totalSeconds;
  final int totalMinutes;
  final int totalHours;
  final int totalDays;
  final int weeks;
  final int remainingDays;
  final int hours;
  final int minutes;
  final int seconds;

  String get statusLabel {
    if (totalSeconds == 0) return 'Now';
    return isPast ? 'Past' : 'Future';
  }
}

/// Computes the absolute time remaining or elapsed between [from] and [target].
CountdownResult countdownBetween(DateTime target, {required DateTime from}) {
  final difference = target.difference(from);
  final isPast = difference.isNegative;
  final absolute = isPast ? -difference : difference;
  final totalDays = absolute.inDays;
  return CountdownResult(
    isPast: isPast,
    totalSeconds: absolute.inSeconds,
    totalMinutes: absolute.inMinutes,
    totalHours: absolute.inHours,
    totalDays: totalDays,
    weeks: totalDays ~/ 7,
    remainingDays: totalDays % 7,
    hours: absolute.inHours % 24,
    minutes: absolute.inMinutes % 60,
    seconds: absolute.inSeconds % 60,
  );
}

class CountdownScreen extends StatefulWidget {
  const CountdownScreen({super.key});

  @override
  State<CountdownScreen> createState() => _CountdownScreenState();
}

class _CountdownScreenState extends State<CountdownScreen> {
  final _targetController = TextEditingController(text: '2027-01-01 00:00');
  late final TextEditingController _referenceController;

  @override
  void initState() {
    super.initState();
    _referenceController = TextEditingController(
      text: formatCountdownInput(DateTime.now()),
    );
  }

  @override
  void dispose() {
    _targetController.dispose();
    _referenceController.dispose();
    super.dispose();
  }

  void _useNow() {
    _referenceController.text = formatCountdownInput(DateTime.now());
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    CountdownResult? result;
    var error = '';
    try {
      final target = parseCountdownDateTime(_targetController.text);
      final reference = parseCountdownDateTime(_referenceController.text);
      result = countdownBetween(target, from: reference);
    } on FormatException catch (exception) {
      error = exception.message;
    }
    final copyText = result == null
        ? ''
        : [
            'Status: ${result.statusLabel}',
            'Days: ${result.totalDays}',
            'Weeks: ${result.weeks}w ${result.remainingDays}d',
            'Hours: ${result.hours}',
            'Minutes: ${result.minutes}',
            'Seconds: ${result.seconds}',
            'Total hours: ${result.totalHours}',
            'Total minutes: ${result.totalMinutes}',
            'Total seconds: ${result.totalSeconds}',
          ].join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('Countdown Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Calculate the time remaining until a future date or elapsed since '
            'a past date, with days, weeks, hours, minutes, and seconds.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _targetController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Target date/time',
              helperText: 'YYYY-MM-DD or YYYY-MM-DD HH:MM:SS.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _referenceController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Reference date/time',
              helperText: 'YYYY-MM-DD or YYYY-MM-DD HH:MM:SS.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _useNow,
              icon: const Icon(Icons.schedule),
              label: const Text('Use current time'),
            ),
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 8),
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
                          'Countdown',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: copyText),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (result == null)
                    Text(
                      'Fix the date/time fields to calculate a countdown.',
                      style: theme.textTheme.bodySmall,
                    )
                  else ...[
                    _CountdownRow(label: 'Status', value: result.statusLabel),
                    _CountdownRow(label: 'Days', value: '${result.totalDays}'),
                    _CountdownRow(
                      label: 'Weeks',
                      value: '${result.weeks}w ${result.remainingDays}d',
                    ),
                    _CountdownRow(label: 'Hours', value: '${result.hours}'),
                    _CountdownRow(label: 'Minutes', value: '${result.minutes}'),
                    _CountdownRow(label: 'Seconds', value: '${result.seconds}'),
                    _CountdownRow(
                      label: 'Total hours',
                      value: '${result.totalHours}',
                    ),
                    _CountdownRow(
                      label: 'Total minutes',
                      value: '${result.totalMinutes}',
                    ),
                    _CountdownRow(
                      label: 'Total seconds',
                      value: '${result.totalSeconds}',
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: result == null
                ? ['Invalid date/time']
                : [result.statusLabel, '${result.totalDays} day(s)'],
          ),
        ],
      ),
    );
  }
}

class _CountdownRow extends StatelessWidget {
  const _CountdownRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
          Text(value, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
