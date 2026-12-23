import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class IcsEventOptions {
  const IcsEventOptions({
    this.title = 'Team Meeting',
    this.start = '2026-12-25T09:00',
    this.end = '2026-12-25T10:00',
    this.location = '',
    this.description = '',
    this.recurrence = 'none',
    this.interval = 1,
    this.count = 0,
  });

  final String title;
  final String start;
  final String end;
  final String location;
  final String description;
  final String recurrence;
  final int interval;
  final int count;
}

DateTime _parseLocalDateTime(String value, String label) {
  final trimmed = value.trim();
  final match = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})[T ](\d{2}):(\d{2})(?::(\d{2}))?$',
  ).firstMatch(trimmed);
  if (match == null) {
    throw FormatException('$label must use YYYY-MM-DDTHH:MM format.');
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final hour = int.parse(match.group(4)!);
  final minute = int.parse(match.group(5)!);
  final second = int.parse(match.group(6) ?? '0');
  final parsed = DateTime.utc(year, month, day, hour, minute, second);
  if (parsed.year != year ||
      parsed.month != month ||
      parsed.day != day ||
      parsed.hour != hour ||
      parsed.minute != minute ||
      parsed.second != second) {
    throw FormatException('$label is not a valid date and time.');
  }
  return parsed;
}

String _formatIcsDateTime(DateTime value) {
  String pad(int number, int width) => number.toString().padLeft(width, '0');
  return '${pad(value.year, 4)}${pad(value.month, 2)}${pad(value.day, 2)}'
      'T${pad(value.hour, 2)}${pad(value.minute, 2)}${pad(value.second, 2)}';
}

String _formatIcsUtc(DateTime value) {
  final utc = value.toUtc();
  return '${_formatIcsDateTime(utc)}Z';
}

String _escapeIcsText(String value) {
  final normalized = value.replaceAll('\r', '');
  return normalized
      .replaceAll('\\', '\\\\')
      .replaceAll(';', '\\;')
      .replaceAll(',', '\\,')
      .replaceAll('\n', '\\n');
}

/// Builds a single-event RFC 5545 iCalendar (`.ics`) document.
String buildIcsEvent(IcsEventOptions options, {DateTime? now}) {
  final title = options.title.trim();
  if (title.isEmpty) {
    throw ArgumentError('Event title is required.');
  }
  if (title.contains('\n') || title.contains('\r')) {
    throw const FormatException('Event title must be a single line.');
  }
  final start = _parseLocalDateTime(options.start, 'Start');
  final end = _parseLocalDateTime(options.end, 'End');
  if (!end.isAfter(start)) {
    throw ArgumentError('End must be after start.');
  }
  final recurrence = options.recurrence.trim().toLowerCase();
  const recurrenceMap = {
    'none': null,
    'daily': 'DAILY',
    'weekly': 'WEEKLY',
    'monthly': 'MONTHLY',
    'yearly': 'YEARLY',
  };
  if (!recurrenceMap.containsKey(recurrence)) {
    throw ArgumentError(
      'Recurrence must be none, daily, weekly, monthly, or yearly.',
    );
  }
  if (options.interval < 1 || options.interval > 999) {
    throw ArgumentError('Recurrence interval must be between 1 and 999.');
  }
  if (options.count < 0 || options.count > 10000) {
    throw ArgumentError('Recurrence count must be between 0 and 10000.');
  }
  final timestamp = (now ?? DateTime.now()).toUtc();
  final uid = 'uid-${timestamp.microsecondsSinceEpoch}@dexor.local';
  final lines = <String>[
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//Dexor//ICS Event Generator//EN',
    'CALSCALE:GREGORIAN',
    'BEGIN:VEVENT',
    'UID:$uid',
    'DTSTAMP:${_formatIcsUtc(timestamp)}',
    'DTSTART:${_formatIcsDateTime(start)}',
    'DTEND:${_formatIcsDateTime(end)}',
    'SUMMARY:${_escapeIcsText(title)}',
  ];
  final location = options.location.trim();
  if (location.isNotEmpty) {
    lines.add('LOCATION:${_escapeIcsText(location)}');
  }
  final description = options.description.trim();
  if (description.isNotEmpty) {
    lines.add('DESCRIPTION:${_escapeIcsText(description)}');
  }
  final frequency = recurrenceMap[recurrence];
  if (frequency != null) {
    final rule = StringBuffer(
      'RRULE:FREQ=$frequency;INTERVAL=${options.interval}',
    );
    if (options.count > 0) rule.write(';COUNT=${options.count}');
    lines.add(rule.toString());
  }
  lines.addAll(['END:VEVENT', 'END:VCALENDAR']);
  return '${lines.join('\r\n')}\r\n';
}

class IcsEventScreen extends StatefulWidget {
  const IcsEventScreen({super.key});

  @override
  State<IcsEventScreen> createState() => _IcsEventScreenState();
}

class _IcsEventScreenState extends State<IcsEventScreen> {
  final _titleController = TextEditingController(text: 'Team Meeting');
  final _startController = TextEditingController(text: '2026-12-25T09:00');
  final _endController = TextEditingController(text: '2026-12-25T10:00');
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _intervalController = TextEditingController(text: '1');
  final _countController = TextEditingController(text: '0');
  String _recurrence = 'none';

  @override
  void dispose() {
    _titleController.dispose();
    _startController.dispose();
    _endController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    _intervalController.dispose();
    _countController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final interval = int.tryParse(_intervalController.text.trim());
    final count = int.tryParse(_countController.text.trim());
    var output = '';
    var error = '';
    if (interval == null || count == null) {
      error = 'Interval and count must be whole numbers.';
    } else {
      try {
        output = buildIcsEvent(
          IcsEventOptions(
            title: _titleController.text,
            start: _startController.text,
            end: _endController.text,
            location: _locationController.text,
            description: _descriptionController.text,
            recurrence: _recurrence,
            interval: interval,
            count: count,
          ),
        );
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('ICS Event Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Create an RFC 5545 iCalendar event with start and end times, '
            'location, description, and optional recurrence rule.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _titleController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Event title',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _startController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Start (YYYY-MM-DDTHH:MM)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _endController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'End (YYYY-MM-DDTHH:MM)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _locationController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Location',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descriptionController,
            minLines: 2,
            maxLines: 5,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Description',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _recurrence,
                  decoration: const InputDecoration(
                    labelText: 'Recurrence',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'none', child: Text('None')),
                    DropdownMenuItem(value: 'daily', child: Text('Daily')),
                    DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                    DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
                    DropdownMenuItem(value: 'yearly', child: Text('Yearly')),
                  ],
                  onChanged: (value) => setState(() {
                    _recurrence = value ?? 'none';
                  }),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _intervalController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Interval',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _countController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Count',
                    helperText: '0 = unlimited',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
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
                          'ICS output',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: output,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 10,
                    maxLines: 24,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
