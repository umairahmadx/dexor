import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class SubtitleCue {
  const SubtitleCue({
    required this.start,
    required this.end,
    required this.text,
  });

  final Duration start;
  final Duration end;
  final String text;
}

String formatSubtitleTimestamp(Duration duration) {
  final totalMilliseconds = duration.inMilliseconds;
  final hours = totalMilliseconds ~/ 3600000;
  final minutes = (totalMilliseconds ~/ 60000) % 60;
  final seconds = (totalMilliseconds ~/ 1000) % 60;
  final milliseconds = totalMilliseconds % 1000;
  final hoursText = hours < 10 ? '0$hours' : '$hours';
  return '$hoursText:${minutes.toString().padLeft(2, '0')}:'
      '${seconds.toString().padLeft(2, '0')}.'
      '${milliseconds.toString().padLeft(3, '0')}';
}

String _decodeSubtitleEntities(String input) {
  return input
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'")
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&');
}

String _cleanSubtitleText(String input) {
  var text = input
      .replaceAll(RegExp(r'\{\\[^}]*\}'), '')
      .replaceAll(RegExp(r'<[^>]+>'), '');
  text = _decodeSubtitleEntities(text);
  text = text.replaceAll(RegExp(r'[ \t]+'), ' ').trim();
  return text;
}

Duration _parseSubtitleTime(
  String? hoursText,
  String minutesText,
  String secondsText,
  String millisText,
) {
  final hours = hoursText == null ? 0 : int.parse(hoursText);
  final minutes = int.parse(minutesText);
  final seconds = int.parse(secondsText);
  final millis = int.parse(millisText);
  if (minutes > 59 || seconds > 59) {
    throw const FormatException(
      'Subtitle timestamp minutes and seconds must be below 60.',
    );
  }
  return Duration(
    hours: hours,
    minutes: minutes,
    seconds: seconds,
    milliseconds: millis,
  );
}

final RegExp _subtitleTimingPattern = RegExp(
  r'^(?:(\d{1,3}):)?(\d{2}):(\d{2})[.,](\d{3})\s*-->\s*'
  r'(?:(\d{1,3}):)?(\d{2}):(\d{2})[.,](\d{3})(?:\s+.*)?$',
);

/// Parses SRT or WebVTT subtitle cues with plain-text cue bodies.
List<SubtitleCue> parseSubtitleCues(String input) {
  if (input.length > 500000) {
    throw ArgumentError('Subtitle input must be at most 500000 characters.');
  }
  final normalized = input
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .trim();
  if (normalized.isEmpty) return const [];
  final blocks = normalized.split(RegExp(r'\n[ \t]*\n'));
  final cues = <SubtitleCue>[];
  for (final rawBlock in blocks) {
    final lines = rawBlock.split('\n');
    final firstLine = lines.first.trim();
    if (firstLine.isEmpty) continue;
    if (firstLine.startsWith('WEBVTT') ||
        firstLine.startsWith('NOTE') ||
        firstLine.startsWith('STYLE') ||
        firstLine.startsWith('REGION')) {
      continue;
    }
    final timingIndex = lines.indexWhere((line) => line.contains('-->'));
    if (timingIndex < 0) {
      throw const FormatException('Invalid subtitle cue: missing timing line.');
    }
    final timingLine = lines[timingIndex].trim();
    final match = _subtitleTimingPattern.firstMatch(timingLine);
    if (match == null) {
      throw FormatException('Invalid subtitle timing line "$timingLine".');
    }
    final start = _parseSubtitleTime(
      match.group(1),
      match.group(2)!,
      match.group(3)!,
      match.group(4)!,
    );
    final end = _parseSubtitleTime(
      match.group(5),
      match.group(6)!,
      match.group(7)!,
      match.group(8)!,
    );
    if (end < start) {
      throw FormatException(
        'Subtitle cue ends before it starts: "$timingLine".',
      );
    }
    final textLines = <String>[];
    for (final rawLine in lines.skip(timingIndex + 1)) {
      final cleaned = _cleanSubtitleText(rawLine);
      if (cleaned.isNotEmpty) textLines.add(cleaned);
    }
    cues.add(SubtitleCue(start: start, end: end, text: textLines.join('\n')));
  }
  return cues;
}

/// Extracts plain transcript text from SRT or WebVTT subtitles.
String subtitleToPlainText(
  String input, {
  bool includeTimestamps = false,
  bool preserveLineBreaks = false,
}) {
  final cues = parseSubtitleCues(input);
  final output = <String>[];
  for (final cue in cues) {
    if (cue.text.isEmpty) continue;
    final body = preserveLineBreaks ? cue.text : cue.text.split('\n').join(' ');
    final prefix = includeTimestamps
        ? '[${formatSubtitleTimestamp(cue.start)} --> '
              '${formatSubtitleTimestamp(cue.end)}] '
        : '';
    output.add('$prefix$body');
  }
  return output.join(preserveLineBreaks ? '\n\n' : '\n');
}

const String _defaultSubtitleInput =
    '1\n'
    '00:00:01,000 --> 00:00:03,500\n'
    '<i>Hello</i> world!\n\n'
    '2\n'
    '00:00:04,000 --> 00:00:06,000\n'
    'Second cue\n'
    'with two lines.\n\n'
    '3\n'
    '00:00:07,000 --> 00:00:09,000\n'
    'Bye &amp; thanks.\n';

class SubtitlePlainScreen extends StatefulWidget {
  const SubtitlePlainScreen({super.key});

  @override
  State<SubtitlePlainScreen> createState() => _SubtitlePlainScreenState();
}

class _SubtitlePlainScreenState extends State<SubtitlePlainScreen> {
  final _controller = TextEditingController(text: _defaultSubtitleInput);
  bool _includeTimestamps = false;
  bool _preserveLineBreaks = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = subtitleToPlainText(
        _controller.text,
        includeTimestamps: _includeTimestamps,
        preserveLineBreaks: _preserveLineBreaks,
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Subtitle to Plain Text')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Extract clean transcript text from SRT or WebVTT subtitles, '
            'stripping timestamps, cue numbers, HTML/ASS tags, and entities.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChip(
                label: const Text('Include timestamps'),
                selected: _includeTimestamps,
                onSelected: (value) =>
                    setState(() => _includeTimestamps = value),
              ),
              FilterChip(
                label: const Text('Preserve cue line breaks'),
                selected: _preserveLineBreaks,
                onSelected: (value) =>
                    setState(() => _preserveLineBreaks = value),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 10,
            maxLines: 18,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'Subtitle input (SRT or WebVTT)',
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Plain text output',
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
                    minLines: 8,
                    maxLines: 20,
                    hint: 'Plain transcript text will appear here',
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
