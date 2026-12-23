import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../subtitle_converter/subtitle_converter_screen.dart'
    show formatSrtTimestamp, formatVttTimestamp, parseSubtitleCues;

class _MergeEntry {
  const _MergeEntry({
    required this.startMs,
    required this.endMs,
    required this.text,
    required this.order,
  });

  final int startMs;
  final int endMs;
  final String text;
  final int order;
}

/// Merges two SRT or WebVTT tracks, applying an optional offset to the second.
String mergeSubtitles(
  String first,
  String second, {
  double secondOffsetSeconds = 0,
  String outputFormat = 'srt',
}) {
  if (!secondOffsetSeconds.isFinite) {
    throw ArgumentError('Offset must be a finite number of seconds.');
  }
  if (first.length > 1000000) {
    throw ArgumentError(
      'First subtitle input must be at most 1000000 characters.',
    );
  }
  if (second.length > 1000000) {
    throw ArgumentError(
      'Second subtitle input must be at most 1000000 characters.',
    );
  }
  final format = outputFormat.toLowerCase();
  if (format != 'srt' && format != 'vtt') {
    throw ArgumentError('Output format must be "srt" or "vtt".');
  }
  final firstCues = parseSubtitleCues(first);
  final secondCues = parseSubtitleCues(second);
  final offsetMs = (secondOffsetSeconds * 1000).round();
  final entries = <_MergeEntry>[];
  var order = 0;
  for (final cue in firstCues) {
    entries.add(
      _MergeEntry(
        startMs: cue.startMs,
        endMs: cue.endMs,
        text: cue.text,
        order: order++,
      ),
    );
  }
  for (final cue in secondCues) {
    final shiftedStart = cue.startMs + offsetMs;
    final shiftedEnd = cue.endMs + offsetMs;
    if (shiftedEnd <= 0) continue;
    final start = shiftedStart < 0 ? 0 : shiftedStart;
    if (shiftedEnd <= start) continue;
    entries.add(
      _MergeEntry(
        startMs: start,
        endMs: shiftedEnd,
        text: cue.text,
        order: order++,
      ),
    );
  }
  entries.sort((a, b) {
    final startComparison = a.startMs.compareTo(b.startMs);
    if (startComparison != 0) return startComparison;
    return a.order.compareTo(b.order);
  });
  if (entries.isEmpty) return '';
  final blocks = <String>[];
  var index = 0;
  for (final entry in entries) {
    index++;
    if (format == 'vtt') {
      blocks.add(
        '${formatVttTimestamp(entry.startMs)} --> '
        '${formatVttTimestamp(entry.endMs)}\n${entry.text}',
      );
    } else {
      blocks.add(
        '$index\n'
        '${formatSrtTimestamp(entry.startMs)} --> '
        '${formatSrtTimestamp(entry.endMs)}\n${entry.text}',
      );
    }
  }
  if (format == 'vtt') return 'WEBVTT\n\n${blocks.join('\n\n')}';
  return blocks.join('\n\n');
}

class SubtitleMergerScreen extends StatefulWidget {
  const SubtitleMergerScreen({super.key});

  @override
  State<SubtitleMergerScreen> createState() => _SubtitleMergerScreenState();
}

class _SubtitleMergerScreenState extends State<SubtitleMergerScreen> {
  final _firstController = TextEditingController(
    text:
        '1\n'
        '00:00:01,000 --> 00:00:03,000\n'
        'First track cue\n'
        '\n'
        '2\n'
        '00:00:05,000 --> 00:00:06,000\n'
        'Second track cue',
  );
  final _secondController = TextEditingController(
    text:
        '1\n'
        '00:00:00,500 --> 00:00:02,000\n'
        'Translated line one\n'
        '\n'
        '2\n'
        '00:00:04,000 --> 00:00:05,000\n'
        'Translated line two',
  );
  final _offsetController = TextEditingController(text: '0');
  bool _vttOutput = false;

  @override
  void dispose() {
    _firstController.dispose();
    _secondController.dispose();
    _offsetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    final offset = double.tryParse(_offsetController.text.trim());
    if (offset == null || !offset.isFinite) {
      error = 'Enter a finite offset in seconds.';
    } else {
      try {
        output = mergeSubtitles(
          _firstController.text,
          _secondController.text,
          secondOffsetSeconds: offset,
          outputFormat: _vttOutput ? 'vtt' : 'srt',
        );
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Subtitle Merger')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Merge two SRT or WebVTT subtitle tracks into one sorted track, '
            'with an optional offset for the second track.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _firstController,
            minLines: 5,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'First subtitle',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _secondController,
            minLines: 5,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'Second subtitle',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _offsetController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Second offset (seconds)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('SRT')),
                  ButtonSegment(value: true, label: Text('VTT')),
                ],
                selected: {_vttOutput},
                onSelectionChanged: (selection) =>
                    setState(() => _vttOutput = selection.first),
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
                          'Merged subtitles',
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
                    maxLines: 16,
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
