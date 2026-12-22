import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';
import '../subtitle_converter/subtitle_converter_screen.dart'
    show formatSrtTimestamp, formatVttTimestamp, parseSubtitleCues;

/// Shifts all subtitle cue timestamps by an offset in seconds.
String shiftSubtitleTimings(String input, double offsetSeconds) {
  if (!offsetSeconds.isFinite) {
    throw ArgumentError('Offset must be a finite number of seconds.');
  }
  final normalized = input
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) return '';
  final isVtt = normalized.trimLeft().startsWith('WEBVTT');
  final cues = parseSubtitleCues(input);
  if (cues.isEmpty) return '';
  final offsetMs = (offsetSeconds * 1000).round();
  final blocks = <String>[];
  var index = 0;
  for (final cue in cues) {
    final shiftedStart = cue.startMs + offsetMs;
    final shiftedEnd = cue.endMs + offsetMs;
    if (shiftedEnd <= 0) continue;
    final start = shiftedStart < 0 ? 0 : shiftedStart;
    final end = shiftedEnd;
    if (end <= start) continue;
    index++;
    if (isVtt) {
      blocks.add(
        '${formatVttTimestamp(start)} --> '
        '${formatVttTimestamp(end)}\n${cue.text}',
      );
    } else {
      blocks.add(
        '$index\n'
        '${formatSrtTimestamp(start)} --> '
        '${formatSrtTimestamp(end)}\n${cue.text}',
      );
    }
  }
  if (blocks.isEmpty) return '';
  if (isVtt) return 'WEBVTT\n\n${blocks.join('\n\n')}';
  return blocks.join('\n\n');
}

class SubtitleShifterScreen extends StatefulWidget {
  const SubtitleShifterScreen({super.key});

  @override
  State<SubtitleShifterScreen> createState() => _SubtitleShifterScreenState();
}

class _SubtitleShifterScreenState extends State<SubtitleShifterScreen> {
  final _offsetController = TextEditingController(text: '1.5');
  String _input =
      '1\n'
      '00:00:01,000 --> 00:00:03,000\n'
      'First cue\n'
      '\n'
      '2\n'
      '00:00:05,000 --> 00:00:06,500\n'
      'Second cue';

  @override
  void dispose() {
    _offsetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final offset = double.tryParse(_offsetController.text.trim());
    var output = '';
    var error = '';
    if (offset == null || !offset.isFinite) {
      error = 'Enter a finite offset in seconds.';
    } else {
      try {
        output = shiftSubtitleTimings(_input, offset);
      } on FormatException catch (exception) {
        error = exception.message;
      } on ArgumentError catch (exception) {
        error = '${exception.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Subtitle Time Shifter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Shift SRT or WebVTT timestamps forward or backward by a number of '
            'seconds, clamping cues at the start and dropping expired cues.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _offsetController,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Offset (seconds)',
              helperText: 'Positive delays subtitles; negative advances them.',
              border: OutlineInputBorder(),
            ),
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
                          'Shifted subtitles',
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
              offset == null
                  ? 'Invalid offset'
                  : 'Offset ${offset >= 0 ? '+' : ''}${offset}s',
              '${_input.length} → ${output.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
