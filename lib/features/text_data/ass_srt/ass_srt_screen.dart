import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../subtitle_converter/subtitle_converter_screen.dart';

const int assSrtMaxInputCharacters = 300000;

final RegExp _assTimestampPattern = RegExp(
  r'^(\d+):(\d{2}):(\d{2})\.(\d{1,3})$',
);

const List<String> _defaultAssEventFormat = [
  'layer',
  'start',
  'end',
  'style',
  'name',
  'marginl',
  'marginr',
  'marginv',
  'effect',
  'text',
];

int _parseAssTimestamp(String raw) {
  final match = _assTimestampPattern.firstMatch(raw.trim());
  if (match == null) {
    throw FormatException('Invalid ASS timestamp: $raw');
  }
  final hours = int.parse(match.group(1)!);
  final minutes = int.parse(match.group(2)!);
  final seconds = int.parse(match.group(3)!);
  if (minutes > 59 || seconds > 59) {
    throw FormatException('Invalid ASS timestamp: $raw');
  }
  final fraction = match.group(4)!;
  final value = int.parse(fraction);
  final millis = fraction.length == 1
      ? value * 100
      : fraction.length == 2
      ? value * 10
      : value;
  return ((hours * 60 + minutes) * 60 + seconds) * 1000 + millis;
}

String _cleanAssText(String raw) {
  var value = raw.replaceAll(RegExp(r'\{[^}]*\}'), '');
  value = value.replaceAll(RegExp(r'\\[Nn]'), '\n');
  value = value.replaceAll(r'\h', ' ');
  final lines = value
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
  return lines.join('\n').trim();
}

List<String> _splitAssFields(String payload, int count) {
  if (count <= 0) return const [];
  final fields = <String>[];
  var start = 0;
  while (fields.length < count - 1) {
    final comma = payload.indexOf(',', start);
    if (comma < 0) {
      throw const FormatException('ASS Dialogue line has too few fields.');
    }
    fields.add(payload.substring(start, comma).trim());
    start = comma + 1;
  }
  fields.add(payload.substring(start));
  return fields;
}

/// Parses `Dialogue:` entries from the `[Events]` section of an ASS/SSA file.
/// Formatting override blocks and `\N`/`\h` escapes are normalized for SRT.
List<SubtitleCue> parseAssDialogues(String input) {
  if (input.trim().isEmpty) {
    throw const FormatException('ASS/SSA input is empty.');
  }
  if (input.length > assSrtMaxInputCharacters) {
    throw ArgumentError(
      'ASS/SSA input must be at most $assSrtMaxInputCharacters characters.',
    );
  }
  final normalized = input
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  final sourceLines = normalized.split('\n');
  if (sourceLines.length > 20000) {
    throw ArgumentError('ASS/SSA input must contain at most 20000 lines.');
  }
  var section = '';
  var fields = List<String>.from(_defaultAssEventFormat);
  var startIndex = 1;
  var endIndex = 2;
  var textIndex = 9;
  final cues = <SubtitleCue>[];
  var sawDialogue = false;

  for (var lineIndex = 0; lineIndex < sourceLines.length; lineIndex++) {
    final line = sourceLines[lineIndex].trim();
    if (line.isEmpty) continue;
    if (line.startsWith('[') && line.endsWith(']')) {
      section = line.substring(1, line.length - 1).trim().toLowerCase();
      continue;
    }
    if (section != 'events') continue;
    final lower = line.toLowerCase();
    if (lower.startsWith('format:')) {
      final payload = line.substring(line.indexOf(':') + 1).trim();
      fields = payload
          .split(',')
          .map((field) => field.trim().toLowerCase())
          .where((field) => field.isNotEmpty)
          .toList();
      startIndex = fields.indexOf('start');
      endIndex = fields.indexOf('end');
      textIndex = fields.indexOf('text');
      if (startIndex < 0 || endIndex < 0 || textIndex < 0) {
        throw FormatException(
          'ASS Events Format line must include Start, End, and Text '
          '(line ${lineIndex + 1}).',
        );
      }
      if (textIndex != fields.length - 1) {
        throw FormatException(
          'ASS Events Format must place Text as the last field '
          '(line ${lineIndex + 1}).',
        );
      }
      continue;
    }
    if (!lower.startsWith('dialogue:')) continue;
    sawDialogue = true;
    final payload = line.substring(line.indexOf(':') + 1).trimLeft();
    final values = _splitAssFields(payload, fields.length);
    final startMs = _parseAssTimestamp(values[startIndex]);
    final endMs = _parseAssTimestamp(values[endIndex]);
    if (endMs < startMs) {
      throw FormatException(
        'ASS Dialogue end time precedes start time on line ${lineIndex + 1}.',
      );
    }
    cues.add(
      SubtitleCue(
        startMs: startMs,
        endMs: endMs,
        text: _cleanAssText(values[textIndex]),
      ),
    );
  }
  if (!sawDialogue) {
    throw const FormatException('ASS input contains no Dialogue events.');
  }
  return cues;
}

/// Converts ASS/SSA dialogue events into SubRip (SRT) subtitles.
String assToSrt(String input) {
  final cues = parseAssDialogues(input);
  final meaningful = <SubtitleCue>[
    for (final cue in cues)
      if (cue.text.trim().isNotEmpty) cue,
  ];
  if (meaningful.isEmpty) {
    throw const FormatException(
      'ASS input has no non-empty Dialogue events to convert.',
    );
  }
  final blocks = <String>[];
  for (var index = 0; index < meaningful.length; index++) {
    final cue = meaningful[index];
    blocks.add(
      '${index + 1}\n'
      '${formatSrtTimestamp(cue.startMs)} --> '
      '${formatSrtTimestamp(cue.endMs)}\n'
      '${cue.text}',
    );
  }
  return blocks.join('\n\n');
}

String _formatAssTimestamp(int milliseconds) {
  final safe = milliseconds < 0 ? 0 : milliseconds;
  final centiseconds = (safe / 10).round();
  final hours = centiseconds ~/ 360000;
  final minutes = (centiseconds ~/ 6000) % 60;
  final seconds = (centiseconds ~/ 100) % 60;
  final fraction = centiseconds % 100;
  String two(int value) => value.toString().padLeft(2, '0');
  return '$hours:${two(minutes)}:${two(seconds)}.${two(fraction)}';
}

String _srtTextToAss(String text) {
  var value = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  value = value
      .replaceAllMapped(RegExp(r'<i>', caseSensitive: false), (_) => r'{\i1}')
      .replaceAllMapped(RegExp(r'</i>', caseSensitive: false), (_) => r'{\i0}')
      .replaceAllMapped(RegExp(r'<b>', caseSensitive: false), (_) => r'{\b1}')
      .replaceAllMapped(RegExp(r'</b>', caseSensitive: false), (_) => r'{\b0}')
      .replaceAllMapped(RegExp(r'<u>', caseSensitive: false), (_) => r'{\u1}')
      .replaceAllMapped(RegExp(r'</u>', caseSensitive: false), (_) => r'{\u0}')
      .replaceAll(RegExp(r'<[^>]+>'), '');
  value = value.trim().replaceAll('\n', r'\N');
  return value;
}

/// Converts SubRip (SRT) cues into an ASS (v4.00+) script.
String srtToAss(
  String input, {
  String title = 'Converted Subtitles',
  int playResX = 1920,
  int playResY = 1080,
}) {
  if (input.trim().isEmpty) {
    throw const FormatException('SRT input is empty.');
  }
  if (input.length > assSrtMaxInputCharacters) {
    throw ArgumentError(
      'SRT input must be at most $assSrtMaxInputCharacters characters.',
    );
  }
  if (playResX <= 0 || playResY <= 0) {
    throw ArgumentError('ASS PlayResX and PlayResY must be positive.');
  }
  final cues = parseSubtitleCues(input);
  if (cues.isEmpty) {
    throw const FormatException('SRT input contains no cues to convert.');
  }
  final cleanedTitle = title.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
  final safeTitle = cleanedTitle.isEmpty ? 'Converted Subtitles' : cleanedTitle;
  final buffer = StringBuffer()
    ..writeln('[Script Info]')
    ..writeln('Title: $safeTitle')
    ..writeln('ScriptType: v4.00+')
    ..writeln('WrapStyle: 0')
    ..writeln('ScaledBorderAndShadow: yes')
    ..writeln('PlayResX: $playResX')
    ..writeln('PlayResY: $playResY')
    ..writeln()
    ..writeln('[V4+ Styles]')
    ..writeln(
      'Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, '
      'OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, '
      'ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, '
      'Alignment, MarginL, MarginR, MarginV, Encoding',
    )
    ..writeln(
      'Style: Default,Arial,48,&H00FFFFFF,&H000000FF,&H00000000,'
      '&H64000000,0,0,0,0,100,100,0,0,1,2,1,2,20,20,20,1',
    )
    ..writeln()
    ..writeln('[Events]')
    ..writeln(
      'Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, '
      'Effect, Text',
    );
  for (final cue in cues) {
    buffer.writeln(
      'Dialogue: 0,${_formatAssTimestamp(cue.startMs)},'
      '${_formatAssTimestamp(cue.endMs)},Default,,0,0,0,,'
      '${_srtTextToAss(cue.text)}',
    );
  }
  return buffer.toString().trimRight();
}

enum _AssSrtMode { assToSrt, srtToAss }

class AssSrtScreen extends StatefulWidget {
  const AssSrtScreen({super.key});

  @override
  State<AssSrtScreen> createState() => _AssSrtScreenState();
}

class _AssSrtScreenState extends State<AssSrtScreen> {
  final _assController = TextEditingController(
    text:
        '[Script Info]\n'
        'Title: Dexor ASS Sample\n'
        'ScriptType: v4.00+\n'
        '\n'
        '[V4+ Styles]\n'
        'Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, '
        'OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, '
        'ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, '
        'Alignment, MarginL, MarginR, MarginV, Encoding\n'
        'Style: Default,Arial,48,&H00FFFFFF,&H000000FF,&H00000000,'
        '&H64000000,0,0,0,0,100,100,0,0,1,2,1,2,20,20,20,1\n'
        '\n'
        '[Events]\n'
        'Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, '
        'Effect, Text\n'
        'Comment: 0,0:00:00.00,0:00:01.00,Default,,0,0,0,,Ignored comment\n'
        'Dialogue: 0,0:00:00.50,0:00:03.00,Default,,0,0,0,,'
        '{\\i1}Hello{\\i0} from ASS\n'
        'Dialogue: 0,0:00:03.25,0:00:06.00,Default,,0,0,0,,'
        'Line one\\NLine two\n',
  );
  final _srtController = TextEditingController(
    text:
        '1\n'
        '00:00:00,500 --> 00:00:03,000\n'
        'First line\n'
        'continued\n'
        '\n'
        '2\n'
        '00:00:03,250 --> 00:00:06,000\n'
        '<i>Second</i> line\n',
  );
  _AssSrtMode _mode = _AssSrtMode.assToSrt;

  @override
  void dispose() {
    _assController.dispose();
    _srtController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final input = _mode == _AssSrtMode.assToSrt
        ? _assController.text
        : _srtController.text;
    var output = '';
    var details = '';
    var error = '';
    try {
      if (_mode == _AssSrtMode.assToSrt) {
        final dialogues = parseAssDialogues(input);
        output = assToSrt(input);
        final cues = parseSubtitleCues(output);
        details =
            'ASS dialogues: ${dialogues.length} · SRT cues: ${cues.length}';
      } else {
        final cues = parseSubtitleCues(input);
        output = srtToAss(input);
        details = 'SRT cues: ${cues.length}';
      }
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final report = '$output\n$details';
    final inputLabel = _mode == _AssSrtMode.assToSrt
        ? 'ASS / SSA input'
        : 'SRT input';
    final outputLabel = _mode == _AssSrtMode.assToSrt
        ? 'SRT output'
        : 'ASS output';
    return Scaffold(
      appBar: AppBar(title: const Text('ASS ↔ SRT Subtitle Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert Advanced SubStation Alpha (ASS/SSA) dialogue events to '
            'SubRip (SRT), or turn SRT cues into an ASS v4.00+ script with '
            'basic italic, bold, and underline styling.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<_AssSrtMode>(
            segments: const [
              ButtonSegment(
                value: _AssSrtMode.assToSrt,
                label: Text('ASS → SRT'),
              ),
              ButtonSegment(
                value: _AssSrtMode.srtToAss,
                label: Text('SRT → ASS'),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (selection) {
              setState(() => _mode = selection.first);
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _mode == _AssSrtMode.assToSrt
                ? _assController
                : _srtController,
            minLines: 8,
            maxLines: 16,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: InputDecoration(
              labelText: inputLabel,
              alignLabelWithHint: true,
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
                          outputLabel,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  if (details.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(details, style: theme.textTheme.bodySmall),
                  ],
                  const SizedBox(height: 8),
                  SelectableText(
                    output,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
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
