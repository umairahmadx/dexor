import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int _maxDiscordUnixSeconds = 253402300799;

/// Discord timestamp markdown formats for one UTC instant.
class DiscordTimestampSet {
  const DiscordTimestampSet({required this.unixSeconds, required this.utc});

  final int unixSeconds;
  final DateTime utc;

  String get shortTime => '<t:$unixSeconds:t>';
  String get longTime => '<t:$unixSeconds:T>';
  String get shortDate => '<t:$unixSeconds:d>';
  String get longDate => '<t:$unixSeconds:D>';
  String get shortDateTime => '<t:$unixSeconds:f>';
  String get longDateTime => '<t:$unixSeconds:F>';
  String get relative => '<t:$unixSeconds:R>';
}

/// Builds Discord timestamp formats from a [DateTime] (converted to UTC).
DiscordTimestampSet buildDiscordTimestamp(DateTime dateTime) {
  final utc = dateTime.toUtc();
  final milliseconds = utc.millisecondsSinceEpoch;
  if (milliseconds < 0) {
    throw const FormatException(
      'Timestamp must be on or after 1970-01-01 00:00:00 UTC.',
    );
  }
  final seconds = milliseconds ~/ 1000;
  if (seconds > _maxDiscordUnixSeconds) {
    throw const FormatException('Timestamp is outside the supported range.');
  }
  return DiscordTimestampSet(
    unixSeconds: seconds,
    utc: DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true),
  );
}

/// Builds Discord timestamp formats from Unix seconds.
DiscordTimestampSet buildDiscordTimestampFromUnix(int unixSeconds) {
  if (unixSeconds < 0 || unixSeconds > _maxDiscordUnixSeconds) {
    throw const FormatException(
      'Unix timestamp must be between 0 and 253402300799 seconds.',
    );
  }
  return DiscordTimestampSet(
    unixSeconds: unixSeconds,
    utc: DateTime.fromMillisecondsSinceEpoch(unixSeconds * 1000, isUtc: true),
  );
}

/// Formats a UTC instant as `YYYY-MM-DD HH:MM:SS UTC`.
String formatDiscordUtc(DateTime dateTime) {
  final utc = dateTime.toUtc();
  final year = utc.year.toString().padLeft(4, '0');
  final month = utc.month.toString().padLeft(2, '0');
  final day = utc.day.toString().padLeft(2, '0');
  final hour = utc.hour.toString().padLeft(2, '0');
  final minute = utc.minute.toString().padLeft(2, '0');
  final second = utc.second.toString().padLeft(2, '0');
  return '$year-$month-$day $hour:$minute:$second UTC';
}

DateTime _parseDiscordUtcInput(String input) {
  final match = RegExp(
    r'^(\d{4})-(\d{1,2})-(\d{1,2})[ T](\d{1,2}):(\d{2})(?::(\d{2}))?$',
  ).firstMatch(input.trim());
  if (match == null) {
    throw const FormatException(
      'Enter a UTC date and time as YYYY-MM-DD HH:MM[:SS].',
    );
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final hour = int.parse(match.group(4)!);
  final minute = int.parse(match.group(5)!);
  final second = match.group(6) == null ? 0 : int.parse(match.group(6)!);
  if (month < 1 || month > 12 || hour > 23 || minute > 59 || second > 59) {
    throw const FormatException('Invalid UTC date or time component.');
  }
  final date = DateTime.utc(year, month, day, hour, minute, second);
  if (date.year != year ||
      date.month != month ||
      date.day != day ||
      date.hour != hour ||
      date.minute != minute ||
      date.second != second) {
    throw const FormatException('Invalid UTC calendar date.');
  }
  return date;
}

class DiscordTimestampScreen extends StatefulWidget {
  const DiscordTimestampScreen({super.key});

  @override
  State<DiscordTimestampScreen> createState() => _DiscordTimestampScreenState();
}

class _DiscordTimestampScreenState extends State<DiscordTimestampScreen> {
  final _unixController = TextEditingController(text: '1700000000');
  final _dateController = TextEditingController(text: '2024-04-20 16:20:00');
  bool _unixMode = true;

  @override
  void dispose() {
    _unixController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    DiscordTimestampSet? timestamps;
    var error = '';
    try {
      if (_unixMode) {
        final seconds = int.tryParse(_unixController.text.trim());
        if (seconds == null) {
          throw const FormatException(
            'Enter a whole-number Unix timestamp in seconds.',
          );
        }
        timestamps = buildDiscordTimestampFromUnix(seconds);
      } else {
        timestamps = buildDiscordTimestamp(
          _parseDiscordUtcInput(_dateController.text),
        );
      }
    } on FormatException catch (caught) {
      error = caught.message;
    }
    final summary = timestamps == null
        ? ''
        : [
            formatDiscordUtc(timestamps.utc),
            'Unix: ${timestamps.unixSeconds}',
            'Short time: ${timestamps.shortTime}',
            'Long time: ${timestamps.longTime}',
            'Short date: ${timestamps.shortDate}',
            'Long date: ${timestamps.longDate}',
            'Short date/time: ${timestamps.shortDateTime}',
            'Long date/time: ${timestamps.longDateTime}',
            'Relative: ${timestamps.relative}',
          ].join('\n');
    return Scaffold(
      appBar: AppBar(title: const Text('Discord Timestamp Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate Discord timestamp markdown from Unix seconds or a UTC '
            'date and time.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Unix timestamp')),
              ButtonSegment(value: false, label: Text('UTC date and time')),
            ],
            selected: {_unixMode},
            onSelectionChanged: (selection) =>
                setState(() => _unixMode = selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _unixMode ? _unixController : _dateController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: _unixMode
                  ? 'Unix timestamp (seconds)'
                  : 'UTC date and time (YYYY-MM-DD HH:MM[:SS])',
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
                          'Discord timestamps',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: summary),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (timestamps != null) ...[
                    _DiscordRow(
                      label: 'UTC time',
                      value: formatDiscordUtc(timestamps.utc),
                    ),
                    _DiscordRow(
                      label: 'Unix seconds',
                      value: '${timestamps.unixSeconds}',
                    ),
                    _DiscordRow(
                      label: 'Short time (:t)',
                      value: timestamps.shortTime,
                    ),
                    _DiscordRow(
                      label: 'Long time (:T)',
                      value: timestamps.longTime,
                    ),
                    _DiscordRow(
                      label: 'Short date (:d)',
                      value: timestamps.shortDate,
                    ),
                    _DiscordRow(
                      label: 'Long date (:D)',
                      value: timestamps.longDate,
                    ),
                    _DiscordRow(
                      label: 'Short date/time (:f)',
                      value: timestamps.shortDateTime,
                    ),
                    _DiscordRow(
                      label: 'Long date/time (:F)',
                      value: timestamps.longDateTime,
                    ),
                    _DiscordRow(
                      label: 'Relative (:R)',
                      value: timestamps.relative,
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

class _DiscordRow extends StatelessWidget {
  const _DiscordRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 152,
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
