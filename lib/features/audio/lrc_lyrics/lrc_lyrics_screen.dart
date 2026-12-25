import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../../text_data/subtitle_converter/subtitle_converter_screen.dart';

const int lrcMaxInputCharacters = 200000;
const int _lrcLastLineDurationMs = 3000;

final RegExp _lrcTimestampPattern = RegExp(
  r'^(\d{1,3}):(\d{2})(?:[.:](\d{1,3}))?$',
);
final RegExp _lrcMetadataPattern = RegExp(r'^([A-Za-z][A-Za-z0-9_-]*):(.*)$');

class LrcLine {
  const LrcLine({required this.timeMs, required this.text});

  final int timeMs;
  final String text;
}

class LrcDocument {
  const LrcDocument({
    required this.metadata,
    required this.lines,
    required this.offsetMs,
  });

  final Map<String, String> metadata;
  final List<LrcLine> lines;
  final int offsetMs;
}

int? _parseLrcTimestampTag(String tag) {
  final match = _lrcTimestampPattern.firstMatch(tag);
  if (match == null) return null;
  final minutes = int.parse(match.group(1)!);
  final seconds = int.parse(match.group(2)!);
  if (seconds > 59) {
    throw FormatException('Invalid LRC timestamp [$tag]: seconds exceed 59.');
  }
  final fraction = match.group(3);
  var millis = 0;
  if (fraction != null) {
    final value = int.parse(fraction);
    if (fraction.length == 1) {
      millis = value * 100;
    } else if (fraction.length == 2) {
      millis = value * 10;
    } else {
      millis = value;
    }
  }
  return (minutes * 60 + seconds) * 1000 + millis;
}

/// Parses LRC lyrics, metadata tags, multiple timestamps per line, and the
/// global `[offset:ms]` tag. The offset is added to timestamps (clamped at 0).
LrcDocument parseLrc(String input) {
  if (input.trim().isEmpty) {
    throw const FormatException('LRC input is empty.');
  }
  if (input.length > lrcMaxInputCharacters) {
    throw ArgumentError(
      'LRC input must be at most $lrcMaxInputCharacters characters.',
    );
  }
  final normalized = input
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  final metadata = <String, String>{};
  final rawLines = <({int timeMs, String text, int order})>[];
  var order = 0;
  final sourceLines = normalized.split('\n');
  if (sourceLines.length > 20000) {
    throw ArgumentError('LRC input must contain at most 20000 lines.');
  }
  for (var lineIndex = 0; lineIndex < sourceLines.length; lineIndex++) {
    var line = sourceLines[lineIndex].trim();
    if (line.isEmpty) continue;
    if (!line.startsWith('[')) {
      throw FormatException(
        'LRC line ${lineIndex + 1} is missing a [mm:ss.xx] timestamp.',
      );
    }
    final tags = <String>[];
    var cursor = 0;
    var malformed = false;
    while (cursor < line.length && line[cursor] == '[') {
      final close = line.indexOf(']', cursor + 1);
      if (close < 0) {
        malformed = true;
        break;
      }
      tags.add(line.substring(cursor + 1, close));
      cursor = close + 1;
    }
    if (malformed) {
      throw FormatException(
        'Unterminated bracket tag on line ${lineIndex + 1}.',
      );
    }
    if (tags.isEmpty) {
      throw FormatException('Malformed LRC line ${lineIndex + 1}.');
    }
    final times = <int>[];
    for (final tag in tags) {
      final parsed = _parseLrcTimestampTag(tag);
      if (parsed != null) times.add(parsed);
    }
    if (times.isEmpty) {
      final metadataMatch = _lrcMetadataPattern.firstMatch(tags.first);
      if (metadataMatch == null || tags.length > 1) {
        throw FormatException(
          'Invalid LRC tag [${tags.first}] on line ${lineIndex + 1}.',
        );
      }
      final key = metadataMatch.group(1)!.toLowerCase();
      final value = metadataMatch.group(2)!.trim();
      metadata[key] = value;
      line = line.substring(cursor).trim();
      if (line.isNotEmpty) {
        throw FormatException(
          'Metadata line ${lineIndex + 1} has trailing text.',
        );
      }
      continue;
    }
    for (final tag in tags) {
      if (_parseLrcTimestampTag(tag) == null) {
        throw FormatException(
          'Invalid LRC timestamp [$tag] on line ${lineIndex + 1}.',
        );
      }
    }
    final text = line.substring(cursor).trim();
    for (final time in times) {
      rawLines.add((timeMs: time, text: text, order: order++));
    }
  }
  var offsetMs = 0;
  final offsetText = metadata['offset'];
  if (offsetText != null && offsetText.isNotEmpty) {
    final parsedOffset = int.tryParse(offsetText);
    if (parsedOffset == null) {
      throw FormatException(
        'LRC offset must be an integer number of milliseconds: $offsetText',
      );
    }
    offsetMs = parsedOffset;
  }
  rawLines.sort((a, b) {
    final timeCompare = a.timeMs.compareTo(b.timeMs);
    if (timeCompare != 0) return timeCompare;
    return a.order.compareTo(b.order);
  });
  final lines = <LrcLine>[
    for (final raw in rawLines)
      LrcLine(
        timeMs: raw.timeMs + offsetMs < 0 ? 0 : raw.timeMs + offsetMs,
        text: raw.text,
      ),
  ];
  return LrcDocument(
    metadata: Map<String, String>.unmodifiable(metadata),
    lines: List<LrcLine>.unmodifiable(lines),
    offsetMs: offsetMs,
  );
}

/// Converts LRC timed lyrics to SubRip (SRT). Cue end times are the next
/// line's start time, with the final cue lasting three seconds.
String lrcToSrt(String input) {
  final document = parseLrc(input);
  final meaningful = <LrcLine>[
    for (final line in document.lines)
      if (line.text.trim().isNotEmpty) line,
  ];
  if (meaningful.isEmpty) {
    throw const FormatException('LRC contains no timed lyrics to convert.');
  }
  final blocks = <String>[];
  var index = 0;
  while (index < meaningful.length) {
    final startMs = meaningful[index].timeMs;
    final texts = <String>[];
    while (index < meaningful.length && meaningful[index].timeMs == startMs) {
      texts.add(meaningful[index].text.trim());
      index++;
    }
    final nextStart = index < meaningful.length
        ? meaningful[index].timeMs
        : startMs + _lrcLastLineDurationMs;
    final endMs = nextStart > startMs
        ? nextStart
        : startMs + _lrcLastLineDurationMs;
    blocks.add(
      '${blocks.length + 1}\n'
      '${formatSrtTimestamp(startMs)} --> ${formatSrtTimestamp(endMs)}\n'
      '${texts.join('\n')}',
    );
  }
  return blocks.join('\n\n');
}

/// Returns the LRC lyric text in chronological order without timestamps.
String lrcToPlainText(String input) {
  final document = parseLrc(input);
  final lines = <String>[
    for (final line in document.lines)
      if (line.text.trim().isNotEmpty) line.text.trim(),
  ];
  if (lines.isEmpty) {
    throw const FormatException('LRC contains no timed lyrics to convert.');
  }
  return lines.join('\n');
}

String _formatLrcTimestamp(int milliseconds, {required bool useMillis}) {
  final safe = milliseconds < 0 ? 0 : milliseconds;
  final minutes = safe ~/ 60000;
  final seconds = (safe ~/ 1000) % 60;
  final millisPart = safe % 1000;
  final fraction = useMillis
      ? millisPart.toString().padLeft(3, '0')
      : (millisPart ~/ 10).toString().padLeft(2, '0');
  return '[${minutes.toString().padLeft(2, '0')}:'
      '${seconds.toString().padLeft(2, '0')}.$fraction]';
}

/// Converts SubRip (SRT) cues into LRC lyrics timestamps.
String srtToLrc(String input) {
  if (input.trim().isEmpty) {
    throw const FormatException('SRT input is empty.');
  }
  if (input.length > lrcMaxInputCharacters) {
    throw ArgumentError(
      'SRT input must be at most $lrcMaxInputCharacters characters.',
    );
  }
  final cues = parseSubtitleCues(input);
  if (cues.isEmpty) {
    throw const FormatException('SRT input contains no cues to convert.');
  }
  final sorted = List<SubtitleCue>.from(cues)
    ..sort((a, b) => a.startMs.compareTo(b.startMs));
  final useMillis = sorted.any((cue) => cue.startMs % 10 != 0);
  final lines = <String>[];
  for (final cue in sorted) {
    final text = cue.text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .join(' ');
    lines.add('${_formatLrcTimestamp(cue.startMs, useMillis: useMillis)}$text');
  }
  return lines.join('\n');
}

enum _LrcMode { lrcToSrt, lrcToText, srtToLrc }

class LrcLyricsScreen extends StatefulWidget {
  const LrcLyricsScreen({super.key});

  @override
  State<LrcLyricsScreen> createState() => _LrcLyricsScreenState();
}

class _LrcLyricsScreenState extends State<LrcLyricsScreen> {
  final _lrcController = TextEditingController(
    text:
        '[ti:Dexor Demo]\n'
        '[ar:Dexor]\n'
        '[offset:+0]\n'
        '[00:00.50]Hello from LRC\n'
        '[00:03.25]This line converts to SRT\n'
        '[00:06.00][00:12.00]Repeated chorus line\n',
  );
  final _srtController = TextEditingController(
    text:
        '1\n'
        '00:00:00,500 --> 00:00:03,000\n'
        'First subtitle line\n'
        '\n'
        '2\n'
        '00:00:03,250 --> 00:00:06,000\n'
        'Second subtitle line\n',
  );
  _LrcMode _mode = _LrcMode.lrcToSrt;

  @override
  void dispose() {
    _lrcController.dispose();
    _srtController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final input = _mode == _LrcMode.srtToLrc
        ? _srtController.text
        : _lrcController.text;
    var output = '';
    var details = '';
    var error = '';
    try {
      if (_mode == _LrcMode.srtToLrc) {
        final cues = parseSubtitleCues(input);
        output = srtToLrc(input);
        details = 'SRT cues: ${cues.length}';
      } else {
        final document = parseLrc(input);
        output = _mode == _LrcMode.lrcToSrt
            ? lrcToSrt(input)
            : lrcToPlainText(input);
        final title = document.metadata['ti'];
        final artist = document.metadata['ar'];
        final metadataParts = <String>[
          if (title != null && title.isNotEmpty) 'Title: $title',
          if (artist != null && artist.isNotEmpty) 'Artist: $artist',
        ];
        details =
            '${metadataParts.isEmpty ? '' : '${metadataParts.join(' · ')} · '}'
            '${document.lines.length} timed line(s) · '
            'Offset: ${document.offsetMs} ms';
      }
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final report = '$output\n$details';
    final inputLabel = switch (_mode) {
      _LrcMode.lrcToSrt => 'LRC lyrics input',
      _LrcMode.lrcToText => 'LRC lyrics input',
      _LrcMode.srtToLrc => 'SRT subtitles input',
    };
    final outputLabel = switch (_mode) {
      _LrcMode.lrcToSrt => 'SRT output',
      _LrcMode.lrcToText => 'Plain text lyrics',
      _LrcMode.srtToLrc => 'LRC output',
    };
    return Scaffold(
      appBar: AppBar(title: const Text('LRC Lyrics Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert LRC timed lyrics to SubRip (SRT) or plain text, or turn '
            'SRT cues into LRC timestamps. Supports metadata tags, multiple '
            'timestamps per line, and the [offset:ms] tag.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<_LrcMode>(
            segments: const [
              ButtonSegment(value: _LrcMode.lrcToSrt, label: Text('LRC → SRT')),
              ButtonSegment(
                value: _LrcMode.lrcToText,
                label: Text('LRC → Text'),
              ),
              ButtonSegment(value: _LrcMode.srtToLrc, label: Text('SRT → LRC')),
            ],
            selected: {_mode},
            onSelectionChanged: (selection) {
              setState(() => _mode = selection.first);
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _mode == _LrcMode.srtToLrc
                ? _srtController
                : _lrcController,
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
