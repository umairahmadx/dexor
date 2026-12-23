import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class ParsedIcsEvent {
  const ParsedIcsEvent({
    required this.summary,
    required this.start,
    required this.end,
    required this.location,
    required this.description,
    required this.uid,
    required this.rrule,
  });

  final String summary;
  final String start;
  final String end;
  final String location;
  final String description;
  final String uid;
  final String rrule;

  String get report {
    final lines = <String>[
      'Summary: ${summary.isEmpty ? '(untitled)' : summary}',
      'Start: ${start.isEmpty ? '(none)' : start}',
      'End: ${end.isEmpty ? '(none)' : end}',
    ];
    if (location.isNotEmpty) lines.add('Location: $location');
    if (description.isNotEmpty) lines.add('Description: $description');
    if (rrule.isNotEmpty) lines.add('RRULE: $rrule');
    return lines.join('\n');
  }
}

List<String> _unfoldIcsLines(String input) {
  final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final unfolded = <String>[];
  for (final line in normalized.split('\n')) {
    if ((line.startsWith(' ') || line.startsWith('\t')) &&
        unfolded.isNotEmpty) {
      unfolded[unfolded.length - 1] = unfolded.last + line.substring(1);
    } else if (line.isNotEmpty) {
      unfolded.add(line);
    }
  }
  return unfolded;
}

String _unescapeIcsValue(String value) {
  final buffer = StringBuffer();
  for (var index = 0; index < value.length; index++) {
    final char = value[index];
    if (char == '\\' && index + 1 < value.length) {
      final next = value[index + 1];
      switch (next) {
        case 'n':
        case 'N':
          buffer.write('\n');
          index++;
          continue;
        case ',':
          buffer.write(',');
          index++;
          continue;
        case ';':
          buffer.write(';');
          index++;
          continue;
        case '\\':
          buffer.write('\\');
          index++;
          continue;
        default:
          break;
      }
    }
    buffer.write(char);
  }
  return buffer.toString();
}

String _formatParsedIcsDate(String raw) {
  final trimmed = raw.trim();
  final match = RegExp(
    r'^(\d{4})(\d{2})(\d{2})(?:T(\d{2})(\d{2})(\d{2})?)?(Z)?$',
  ).firstMatch(trimmed);
  if (match == null) return trimmed;
  final date = '${match.group(1)}-${match.group(2)}-${match.group(3)}';
  if (match.group(4) == null) return date;
  final time = '${match.group(4)}:${match.group(5)}';
  final suffix = match.group(7) == 'Z' ? ' UTC' : ' (floating)';
  return '$date $time$suffix';
}

/// Parses VEVENT blocks from iCalendar text into structured events.
List<ParsedIcsEvent> parseIcsEvents(String input) {
  if (input.length > 200000) {
    throw ArgumentError('ICS input must be at most 200000 characters.');
  }
  final lines = _unfoldIcsLines(input);
  final events = <ParsedIcsEvent>[];
  Map<String, String>? current;
  for (var index = 0; index < lines.length; index++) {
    final line = lines[index].trim();
    final upper = line.toUpperCase();
    if (upper == 'BEGIN:VEVENT') {
      if (current != null) {
        throw const FormatException('Nested VEVENT blocks are not supported.');
      }
      current = <String, String>{};
      continue;
    }
    if (upper == 'END:VEVENT') {
      if (current == null) {
        throw const FormatException('END:VEVENT without BEGIN:VEVENT.');
      }
      events.add(
        ParsedIcsEvent(
          summary: current['SUMMARY'] ?? '',
          start: _formatParsedIcsDate(current['DTSTART'] ?? ''),
          end: _formatParsedIcsDate(current['DTEND'] ?? ''),
          location: current['LOCATION'] ?? '',
          description: current['DESCRIPTION'] ?? '',
          uid: current['UID'] ?? '',
          rrule: current['RRULE'] ?? '',
        ),
      );
      current = null;
      continue;
    }
    if (current == null) continue;
    final separator = line.indexOf(':');
    if (separator <= 0) {
      throw FormatException('Invalid property on line ${index + 1}: "$line".');
    }
    final namePart = line.substring(0, separator);
    final propertyName = namePart.split(';').first.trim().toUpperCase();
    final value = _unescapeIcsValue(line.substring(separator + 1));
    current[propertyName] = value;
  }
  if (current != null) {
    throw const FormatException('Unclosed VEVENT block.');
  }
  return List<ParsedIcsEvent>.unmodifiable(events);
}

class IcsParserScreen extends StatefulWidget {
  const IcsParserScreen({super.key});

  @override
  State<IcsParserScreen> createState() => _IcsParserScreenState();
}

class _IcsParserScreenState extends State<IcsParserScreen> {
  final _controller = TextEditingController(
    text:
        'BEGIN:VCALENDAR\r\n'
        'VERSION:2.0\r\n'
        'BEGIN:VEVENT\r\n'
        'UID:demo@dexor.local\r\n'
        'DTSTART:20261225T090000\r\n'
        'DTEND:20261225T100000\r\n'
        'SUMMARY:Holiday Planning\r\n'
        'LOCATION:Room 1\r\n'
        'END:VEVENT\r\n'
        'END:VCALENDAR\r\n',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var events = const <ParsedIcsEvent>[];
    var error = '';
    try {
      events = parseIcsEvents(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('ICS Event Parser')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Parse VEVENT blocks from iCalendar (.ics) text, unfolding lines '
            'and unescaping summaries, dates, locations, notes, and RRULEs.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 9,
            maxLines: 18,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'ICS input',
              alignLabelWithHint: true,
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
                  Text(
                    'Parsed events',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (events.isEmpty)
                    Text(
                      'No VEVENT blocks found.',
                      style: theme.textTheme.bodySmall,
                    )
                  else
                    for (var index = 0; index < events.length; index++) ...[
                      if (index > 0) const Divider(),
                      SelectableText(
                        events[index].report,
                        style: const TextStyle(fontFamily: 'monospace'),
                      ),
                    ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(info: ['${events.length} event(s)']),
        ],
      ),
    );
  }
}
