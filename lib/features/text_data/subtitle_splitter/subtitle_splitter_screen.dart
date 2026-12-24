import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../subtitle_converter/subtitle_converter_screen.dart'
    show formatSrtTimestamp, formatVttTimestamp, parseSubtitleCues, SubtitleCue;

List<String> _subtitleWordUnits(String text, int maxChars) {
  final units = <String>[];
  final words = text
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList();
  for (final word in words) {
    if (word.length <= maxChars) {
      units.add(word);
    } else {
      for (var start = 0; start < word.length; start += maxChars) {
        final end = start + maxChars < word.length
            ? start + maxChars
            : word.length;
        units.add(word.substring(start, end));
      }
    }
  }
  return units;
}

List<List<String>> _groupSubtitleUnits(List<String> units, int maxChars) {
  final chunks = <List<String>>[];
  var current = <String>[];
  var currentLength = 0;
  for (final unit in units) {
    final candidate = current.isEmpty
        ? unit.length
        : currentLength + 1 + unit.length;
    if (current.isNotEmpty && candidate > maxChars) {
      chunks.add(current);
      current = [unit];
      currentLength = unit.length;
    } else {
      current.add(unit);
      currentLength = candidate;
    }
  }
  if (current.isNotEmpty) chunks.add(current);
  return chunks;
}

void _splitLargestChunk(List<List<String>> chunks) {
  var bestIndex = -1;
  var bestLength = -1;
  for (var index = 0; index < chunks.length; index++) {
    if (chunks[index].length < 2) continue;
    final length = chunks[index].join(' ').length;
    if (length > bestLength) {
      bestLength = length;
      bestIndex = index;
    }
  }
  if (bestIndex < 0) return;
  final chunk = chunks[bestIndex];
  var splitAt = 1;
  var bestDifference = double.infinity;
  for (var index = 1; index < chunk.length; index++) {
    final left = chunk.sublist(0, index).join(' ').length;
    final right = chunk.sublist(index).join(' ').length;
    final difference = (left - right).abs().toDouble();
    if (difference < bestDifference) {
      bestDifference = difference;
      splitAt = index;
    }
  }
  chunks
    ..removeAt(bestIndex)
    ..insertAll(bestIndex, [chunk.sublist(0, splitAt), chunk.sublist(splitAt)]);
}

List<SubtitleCue> _splitCue(
  SubtitleCue cue, {
  required int maxChars,
  required int maxDurationMs,
}) {
  final lines = cue.text.split('\n');
  final tooLongLine = lines.any((line) => line.length > maxChars);
  final duration = cue.endMs - cue.startMs;
  final tooLongDuration = duration > maxDurationMs;
  if (!tooLongLine && !tooLongDuration) return [cue];
  final units = _subtitleWordUnits(cue.text, maxChars);
  if (units.isEmpty) return [cue];
  final chunks = _groupSubtitleUnits(units, maxChars);
  final requiredForDuration = (duration + maxDurationMs - 1) ~/ maxDurationMs;
  final targetCount = requiredForDuration > chunks.length
      ? requiredForDuration
      : chunks.length;
  while (chunks.length < targetCount) {
    final before = chunks.length;
    _splitLargestChunk(chunks);
    if (chunks.length == before) break;
  }
  final texts = chunks.map((chunk) => chunk.join(' ')).toList();
  final weights = texts.map((text) => text.isEmpty ? 1 : text.length).toList();
  final totalWeight = weights.fold<int>(0, (sum, weight) => sum + weight);
  var elapsedWeight = 0;
  var segmentStart = cue.startMs;
  final result = <SubtitleCue>[];
  for (var index = 0; index < texts.length; index++) {
    final isLast = index == texts.length - 1;
    int segmentEnd;
    if (isLast) {
      segmentEnd = cue.endMs;
    } else {
      elapsedWeight += weights[index];
      segmentEnd = cue.startMs + duration * elapsedWeight ~/ totalWeight;
      if (segmentEnd < segmentStart) segmentEnd = segmentStart;
      if (segmentEnd > cue.endMs) segmentEnd = cue.endMs;
    }
    result.add(
      SubtitleCue(startMs: segmentStart, endMs: segmentEnd, text: texts[index]),
    );
    segmentStart = segmentEnd;
  }
  return result;
}

/// Splits cues that exceed the line-length or duration limits.
List<SubtitleCue> splitLongSubtitleCues(
  List<SubtitleCue> cues, {
  int maxChars = 42,
  int maxDurationMs = 7000,
}) {
  if (maxChars < 1) {
    throw ArgumentError('Max characters per cue must be at least 1.');
  }
  if (maxDurationMs < 1) {
    throw ArgumentError('Max cue duration must be at least 1 ms.');
  }
  final result = <SubtitleCue>[];
  for (final cue in cues) {
    result.addAll(
      _splitCue(cue, maxChars: maxChars, maxDurationMs: maxDurationMs),
    );
  }
  return result;
}

/// Splits long SRT or WebVTT cues while preserving the input format.
String splitSubtitleText(
  String input, {
  int maxChars = 42,
  int maxDurationMs = 7000,
}) {
  if (input.length > 500000) {
    throw ArgumentError('Subtitle input must be at most 500000 characters.');
  }
  final normalized = input
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) {
    throw const FormatException('Subtitle input is required.');
  }
  final isVtt = normalized.trimLeft().toUpperCase().startsWith('WEBVTT');
  final cues = parseSubtitleCues(normalized);
  if (cues.isEmpty) {
    throw const FormatException('No subtitle cues found.');
  }
  final split = splitLongSubtitleCues(
    cues,
    maxChars: maxChars,
    maxDurationMs: maxDurationMs,
  );
  if (isVtt) {
    final blocks = [
      for (final cue in split)
        '${formatVttTimestamp(cue.startMs)} --> '
            '${formatVttTimestamp(cue.endMs)}\n${cue.text}',
    ];
    return 'WEBVTT\n\n${blocks.join('\n\n')}';
  }
  final blocks = <String>[];
  for (var index = 0; index < split.length; index++) {
    final cue = split[index];
    blocks.add(
      '${index + 1}\n'
      '${formatSrtTimestamp(cue.startMs)} --> '
      '${formatSrtTimestamp(cue.endMs)}\n'
      '${cue.text}',
    );
  }
  return blocks.join('\n\n');
}

class SubtitleSplitterScreen extends StatefulWidget {
  const SubtitleSplitterScreen({super.key});

  @override
  State<SubtitleSplitterScreen> createState() => _SubtitleSplitterScreenState();
}

class _SubtitleSplitterScreenState extends State<SubtitleSplitterScreen> {
  final _inputController = TextEditingController(
    text:
        '1\n'
        '00:00:01,000 --> 00:00:09,000\n'
        'This is a deliberately long subtitle cue that should be split into shorter readable pieces.\n\n'
        '2\n'
        '00:00:10,000 --> 00:00:12,000\n'
        'Short cue.\n',
  );
  final _maxCharsController = TextEditingController(text: '42');
  final _maxDurationController = TextEditingController(text: '7000');

  @override
  void dispose() {
    _inputController.dispose();
    _maxCharsController.dispose();
    _maxDurationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      final maxChars = int.tryParse(_maxCharsController.text.trim());
      final maxDuration = int.tryParse(_maxDurationController.text.trim());
      if (maxChars == null || maxChars < 1) {
        throw ArgumentError(
          'Max characters per cue must be a positive integer.',
        );
      }
      if (maxDuration == null || maxDuration < 1) {
        throw ArgumentError('Max cue duration must be a positive integer.');
      }
      output = splitSubtitleText(
        _inputController.text,
        maxChars: maxChars,
        maxDurationMs: maxDuration,
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Subtitle Cue Splitter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Split long SRT or WebVTT cues by maximum characters per cue and '
            'maximum duration, dividing timing proportionally and renumbering.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _inputController,
            minLines: 8,
            maxLines: 16,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'Subtitle input (SRT or VTT)',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _maxCharsController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Max characters per cue',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _maxDurationController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Max cue duration (ms)',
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
                          'Split subtitles',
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
