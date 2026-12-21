import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class SubtitleCue {
  const SubtitleCue({
    required this.startMs,
    required this.endMs,
    required this.text,
  });

  final int startMs;
  final int endMs;
  final String text;
}

final _timestampPattern = RegExp(r'^(?:(\d+):)?(\d{2}):(\d{2})[.,](\d{3})$');

int _parseTimestamp(String raw) {
  final match = _timestampPattern.firstMatch(raw.trim());
  if (match == null) {
    throw FormatException('Invalid subtitle timestamp: $raw');
  }
  final hours = int.tryParse(match.group(1) ?? '0') ?? 0;
  final minutes = int.parse(match.group(2)!);
  final seconds = int.parse(match.group(3)!);
  final millis = int.parse(match.group(4)!);
  if (minutes > 59 || seconds > 59) {
    throw FormatException('Invalid subtitle timestamp: $raw');
  }
  return ((hours * 60 + minutes) * 60 + seconds) * 1000 + millis;
}

/// Parses SRT or WebVTT cues into a normalized list.
List<SubtitleCue> parseSubtitleCues(String input) {
  final normalized = input
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) return const [];
  final lines = normalized.split('\n');
  var startLine = 0;
  while (startLine < lines.length && lines[startLine].trim().isEmpty) {
    startLine++;
  }
  if (startLine < lines.length &&
      lines[startLine].trim().startsWith('WEBVTT')) {
    startLine++;
    while (startLine < lines.length && lines[startLine].trim().isNotEmpty) {
      startLine++;
    }
  }
  final cues = <SubtitleCue>[];
  final block = <String>[];

  void processBlock() {
    if (block.isEmpty) return;
    final first = block.first.trim();
    final upperFirst = first.toUpperCase();
    if (upperFirst == 'NOTE' ||
        upperFirst.startsWith('NOTE ') ||
        upperFirst == 'STYLE' ||
        upperFirst.startsWith('STYLE ') ||
        upperFirst == 'REGION' ||
        upperFirst.startsWith('REGION ')) {
      block.clear();
      return;
    }
    final arrowIndex = block.indexWhere((line) => line.contains('-->'));
    if (arrowIndex == -1) {
      throw const FormatException('Invalid subtitle block: missing timestamp.');
    }
    final timingParts = block[arrowIndex].split('-->');
    if (timingParts.length != 2) {
      throw FormatException(
        'Invalid subtitle timestamp: ${block[arrowIndex].trim()}',
      );
    }
    final startRaw = timingParts[0].trim();
    final rightTokens = timingParts[1].trim().split(RegExp(r'\s+'));
    final endRaw = rightTokens.isEmpty ? '' : rightTokens.first;
    final startMs = _parseTimestamp(startRaw);
    final endMs = _parseTimestamp(endRaw);
    if (endMs < startMs) {
      throw const FormatException(
        'Subtitle end time must not be before start time.',
      );
    }
    final text = block.sublist(arrowIndex + 1).join('\n');
    cues.add(SubtitleCue(startMs: startMs, endMs: endMs, text: text));
    block.clear();
  }

  for (var i = startLine; i < lines.length; i++) {
    if (lines[i].trim().isEmpty) {
      processBlock();
    } else {
      block.add(lines[i]);
    }
  }
  processBlock();
  return cues;
}

String _pad2(int value) => value.toString().padLeft(2, '0');

String _formatTimestamp(int milliseconds, String separator) {
  final safe = milliseconds < 0 ? 0 : milliseconds;
  final hours = safe ~/ 3600000;
  final minutes = (safe ~/ 60000) % 60;
  final seconds = (safe ~/ 1000) % 60;
  final millis = safe % 1000;
  return '${_pad2(hours)}:${_pad2(minutes)}:${_pad2(seconds)}'
      '$separator${millis.toString().padLeft(3, '0')}';
}

String formatSrtTimestamp(int milliseconds) =>
    _formatTimestamp(milliseconds, ',');

String formatVttTimestamp(int milliseconds) =>
    _formatTimestamp(milliseconds, '.');

/// Converts SubRip (SRT) subtitle text to WebVTT.
String srtToVtt(String input) {
  final cues = parseSubtitleCues(input);
  if (cues.isEmpty) return '';
  final blocks = <String>[];
  for (final cue in cues) {
    blocks.add(
      '${formatVttTimestamp(cue.startMs)} --> '
      '${formatVttTimestamp(cue.endMs)}\n${cue.text}',
    );
  }
  return 'WEBVTT\n\n${blocks.join('\n\n')}';
}

String _stripVttMarkup(String text) {
  return text
      .replaceAll(
        RegExp(r'</?v(?:\.[^\s>]+)?(?:\s+[^>]*)?>', caseSensitive: false),
        '',
      )
      .replaceAll(
        RegExp(r'</?c(?:\.[^\s>]+)?(?:\s+[^>]*)?>', caseSensitive: false),
        '',
      )
      .replaceAll(RegExp(r'</?lang(?:\s+[^>]*)?>', caseSensitive: false), '')
      .replaceAll(RegExp(r'<(?:(\d+):)?\d{2}:\d{2}[.,]\d{3}>'), '');
}

/// Converts WebVTT subtitle text to SubRip (SRT).
String vttToSrt(String input) {
  final cues = parseSubtitleCues(input);
  if (cues.isEmpty) return '';
  final blocks = <String>[];
  for (var i = 0; i < cues.length; i++) {
    final cue = cues[i];
    blocks.add(
      '${i + 1}\n'
      '${formatSrtTimestamp(cue.startMs)} --> '
      '${formatSrtTimestamp(cue.endMs)}\n'
      '${_stripVttMarkup(cue.text)}',
    );
  }
  return blocks.join('\n\n');
}

class SubtitleConverterScreen extends StatefulWidget {
  const SubtitleConverterScreen({super.key});

  @override
  State<SubtitleConverterScreen> createState() =>
      _SubtitleConverterScreenState();
}

class _SubtitleConverterScreenState extends State<SubtitleConverterScreen> {
  String _input =
      '1\n'
      '00:00:01,000 --> 00:00:04,000\n'
      'Hello world!\n'
      '\n'
      '2\n'
      '00:00:05,500 --> 00:00:08,250\n'
      '<i>Second cue</i>\n'
      'with two lines';
  String _mode = 'srt-vtt';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    if (_input.trim().isNotEmpty) {
      try {
        output = _mode == 'srt-vtt' ? srtToVtt(_input) : vttToSrt(_input);
      } on FormatException catch (exception) {
        error = exception.message;
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Subtitle Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert subtitles between SubRip (.srt) and WebVTT (.vtt), '
            'normalizing timestamps, cue numbering, and VTT-only markup.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _mode,
            decoration: const InputDecoration(
              labelText: 'Conversion',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'srt-vtt', child: Text('SRT → WebVTT')),
              DropdownMenuItem(value: 'vtt-srt', child: Text('WebVTT → SRT')),
            ],
            onChanged: (value) => setState(() => _mode = value ?? 'srt-vtt'),
          ),
          const SizedBox(height: 16),
          Text('Subtitle input', style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          ThemedCodeEditor(
            initialValue: _input,
            onChanged: (value) => setState(() => _input = value),
            minLines: 8,
            maxLines: 16,
            hint: 'Paste SRT or WebVTT subtitles here…',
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
                          'Converted subtitles',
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
                    minLines: 6,
                    maxLines: 14,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              _mode == 'srt-vtt' ? 'SRT → WebVTT' : 'WebVTT → SRT',
              '${_input.length} → ${output.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
