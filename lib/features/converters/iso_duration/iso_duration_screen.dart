import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int isoSecondsPerMinute = 60;
const int isoSecondsPerHour = 3600;
const int isoSecondsPerDay = 86400;
const int isoMaxComponentValue = 1000000;
const int isoMaxDurationSeconds = 86400000000;

final _isoDurationPattern = RegExp(
  r'^([+-])?P(?:(\d+)Y)?(?:(\d+)M)?(?:(\d+)W)?(?:(\d+)D)?'
  r'(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?$',
);

class IsoDuration {
  const IsoDuration({
    this.years = 0,
    this.months = 0,
    this.weeks = 0,
    this.days = 0,
    this.hours = 0,
    this.minutes = 0,
    this.seconds = 0,
    this.negative = false,
  });

  final int years;
  final int months;
  final int weeks;
  final int days;
  final int hours;
  final int minutes;
  final int seconds;
  final bool negative;

  bool get isZero =>
      years == 0 &&
      months == 0 &&
      weeks == 0 &&
      days == 0 &&
      hours == 0 &&
      minutes == 0 &&
      seconds == 0;

  /// Total seconds using 365-day years and 30-day months for calendar units.
  int get totalSeconds {
    final magnitude =
        ((years * 365 + months * 30 + weeks * 7 + days) * isoSecondsPerDay) +
        hours * isoSecondsPerHour +
        minutes * isoSecondsPerMinute +
        seconds;
    if (magnitude == 0) return 0;
    return negative ? -magnitude : magnitude;
  }
}

void _validateIsoComponents(IsoDuration duration) {
  final components = [
    duration.years,
    duration.months,
    duration.weeks,
    duration.days,
    duration.hours,
    duration.minutes,
    duration.seconds,
  ];
  for (final component in components) {
    if (component < 0 || component > isoMaxComponentValue) {
      throw ArgumentError(
        'Each duration component must be between 0 and 1,000,000.',
      );
    }
  }
}

/// Parses an ISO 8601 duration such as `P1DT2H30M` or `-PT45S`.
IsoDuration parseIsoDuration(String input) {
  final text = input.trim();
  if (text.isEmpty) {
    throw const FormatException('Enter an ISO 8601 duration.');
  }
  final match = _isoDurationPattern.firstMatch(text);
  if (match == null) {
    throw FormatException(
      'Invalid ISO 8601 duration "$input". Use forms like P1DT2H30M or PT45S.',
    );
  }
  final yearText = match.group(2);
  final monthText = match.group(3);
  final weekText = match.group(4);
  final dayText = match.group(5);
  final hourText = match.group(6);
  final minuteText = match.group(7);
  final secondText = match.group(8);
  final hasTimeDesignator = text.contains('T');
  final hasTimeComponent =
      hourText != null || minuteText != null || secondText != null;
  final hasAnyComponent =
      yearText != null ||
      monthText != null ||
      weekText != null ||
      dayText != null ||
      hasTimeComponent;
  if (!hasAnyComponent) {
    throw const FormatException(
      'ISO 8601 duration must include at least one component.',
    );
  }
  if (hasTimeDesignator && !hasTimeComponent) {
    throw const FormatException(
      'Time designator T must be followed by hours, minutes, or seconds.',
    );
  }
  if (weekText != null &&
      (yearText != null ||
          monthText != null ||
          dayText != null ||
          hasTimeComponent)) {
    throw const FormatException(
      'Weeks cannot be combined with other ISO 8601 duration components.',
    );
  }
  int component(String? raw) {
    if (raw == null) return 0;
    final value = int.tryParse(raw);
    if (value == null || value < 0 || value > isoMaxComponentValue) {
      throw FormatException(
        'Each component must be between 0 and ${isoMaxComponentValue.toString()}.',
      );
    }
    return value;
  }

  final duration = IsoDuration(
    years: component(yearText),
    months: component(monthText),
    weeks: component(weekText),
    days: component(dayText),
    hours: component(hourText),
    minutes: component(minuteText),
    seconds: component(secondText),
    negative: match.group(1) == '-',
  );
  if (duration.isZero) {
    return const IsoDuration();
  }
  return duration;
}

/// Formats [duration] as a canonical ISO 8601 duration string.
String formatIsoDuration(IsoDuration duration) {
  _validateIsoComponents(duration);
  if (duration.isZero) return 'PT0S';
  final dateParts = <String>[];
  if (duration.years > 0) dateParts.add('${duration.years}Y');
  if (duration.months > 0) dateParts.add('${duration.months}M');
  if (duration.weeks > 0) dateParts.add('${duration.weeks}W');
  if (duration.days > 0) dateParts.add('${duration.days}D');
  final timeParts = <String>[];
  if (duration.hours > 0) timeParts.add('${duration.hours}H');
  if (duration.minutes > 0) timeParts.add('${duration.minutes}M');
  if (duration.seconds > 0) timeParts.add('${duration.seconds}S');
  final buffer = StringBuffer();
  if (duration.negative) buffer.write('-');
  buffer.write('P');
  buffer.write(dateParts.join());
  if (timeParts.isNotEmpty) {
    buffer.write('T');
    buffer.write(timeParts.join());
  }
  return buffer.toString();
}

/// Formats [duration] as a human-readable component breakdown.
String formatIsoDurationBreakdown(IsoDuration duration) {
  _validateIsoComponents(duration);
  if (duration.isZero) return '0 seconds';
  final parts = <String>[];
  void add(int value, String singular) {
    if (value <= 0) return;
    parts.add('$value $singular${value == 1 ? '' : 's'}');
  }

  add(duration.years, 'year');
  add(duration.months, 'month');
  add(duration.weeks, 'week');
  add(duration.days, 'day');
  add(duration.hours, 'hour');
  add(duration.minutes, 'minute');
  add(duration.seconds, 'second');
  final sign = duration.negative ? '-' : '';
  return '$sign${parts.join(', ')}';
}

/// Formats a whole number of seconds as an ISO 8601 duration.
String formatIsoDurationFromSeconds(int totalSeconds) {
  if (totalSeconds.abs() > isoMaxDurationSeconds) {
    throw ArgumentError(
      'Total seconds must be between -$isoMaxDurationSeconds and $isoMaxDurationSeconds.',
    );
  }
  if (totalSeconds == 0) return 'PT0S';
  final negative = totalSeconds < 0;
  var remaining = totalSeconds.abs();
  final days = remaining ~/ isoSecondsPerDay;
  remaining %= isoSecondsPerDay;
  final hours = remaining ~/ isoSecondsPerHour;
  remaining %= isoSecondsPerHour;
  final minutes = remaining ~/ isoSecondsPerMinute;
  remaining %= isoSecondsPerMinute;
  return formatIsoDuration(
    IsoDuration(
      days: days,
      hours: hours,
      minutes: minutes,
      seconds: remaining,
      negative: negative,
    ),
  );
}

class IsoDurationScreen extends StatefulWidget {
  const IsoDurationScreen({super.key});

  @override
  State<IsoDurationScreen> createState() => _IsoDurationScreenState();
}

class _IsoDurationScreenState extends State<IsoDurationScreen> {
  final _inputController = TextEditingController(text: 'P1DT2H30M');
  String _mode = 'parse';

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final input = _inputController.text.trim();
    var output = '';
    var error = '';
    final details = <String>[];
    var statusInfo = <String>[
      _mode == 'parse' ? 'Paste an ISO 8601 duration' : 'Enter total seconds',
    ];
    if (_mode == 'parse') {
      try {
        final duration = parseIsoDuration(input);
        final seconds = duration.totalSeconds;
        output = formatIsoDuration(duration);
        details.add('Total seconds: $seconds');
        details.add('Breakdown: ${formatIsoDurationBreakdown(duration)}');
        details.add(
          'Note: years use 365 days and months use 30 days for total seconds.',
        );
        statusInfo = [output, '$seconds s'];
      } on FormatException catch (exception) {
        error = exception.message;
      }
    } else {
      final seconds = int.tryParse(input);
      if (seconds == null) {
        error = 'Enter a whole number of seconds.';
      } else {
        try {
          output = formatIsoDurationFromSeconds(seconds);
          details.add('Total seconds: $seconds');
          statusInfo = [output, '$seconds s'];
        } on ArgumentError catch (exception) {
          error = '${exception.message}';
        }
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('ISO 8601 Duration Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Parse ISO 8601 durations into total seconds or format seconds as '
            'ISO 8601 duration strings for APIs, schedules, and logs.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _mode,
            decoration: const InputDecoration(
              labelText: 'Conversion mode',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(
                value: 'parse',
                child: Text('ISO 8601 → Total seconds'),
              ),
              DropdownMenuItem(
                value: 'format',
                child: Text('Total seconds → ISO 8601'),
              ),
            ],
            onChanged: (value) => setState(() => _mode = value ?? 'parse'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _inputController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: _mode == 'parse'
                  ? 'ISO 8601 duration'
                  : 'Total seconds',
              hintText: _mode == 'parse'
                  ? 'Example: P1DT2H30M or -PT45S'
                  : 'Example: 90061 or -5400',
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
                          'Converted duration',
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
                    output.isEmpty ? '—' : output,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontFamily: 'monospace',
                    ),
                  ),
                  for (final detail in details) ...[
                    const SizedBox(height: 6),
                    Text(detail, style: theme.textTheme.bodySmall),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(info: statusInfo),
        ],
      ),
    );
  }
}
