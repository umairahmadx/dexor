import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const timecodeFrameRates = <int>[24, 25, 30, 60];

class TimecodeValue {
  const TimecodeValue({
    required this.hours,
    required this.minutes,
    required this.seconds,
    required this.frames,
    required this.framesPerSecond,
    required this.totalFrames,
    required this.secondsValue,
  });

  final int hours;
  final int minutes;
  final int seconds;
  final int frames;
  final int framesPerSecond;
  final int totalFrames;
  final double secondsValue;
}

void _validateFrameRate(int fps) {
  if (!timecodeFrameRates.contains(fps)) {
    throw ArgumentError('Frame rate must be 24, 25, 30, or 60 fps.');
  }
}

String _twoDigits(int value) => value.toString().padLeft(2, '0');

/// Converts seconds to non-drop `HH:MM:SS:FF` timecode at [fps].
String secondsToTimecode(double seconds, {int fps = 25}) {
  _validateFrameRate(fps);
  if (!seconds.isFinite || seconds < 0 || seconds > 359999.999) {
    throw ArgumentError('Seconds must be between 0 and 359,999.999.');
  }
  final totalFrames = (seconds * fps).round();
  final framesPerHour = fps * 3600;
  final framesPerMinute = fps * 60;
  final hours = totalFrames ~/ framesPerHour;
  var remainder = totalFrames % framesPerHour;
  final minutes = remainder ~/ framesPerMinute;
  remainder %= framesPerMinute;
  final secs = remainder ~/ fps;
  final frames = remainder % fps;
  return '${_twoDigits(hours)}:${_twoDigits(minutes)}:'
      '${_twoDigits(secs)}:${_twoDigits(frames)}';
}

/// Parses non-drop `HH:MM:SS:FF` timecode at [fps].
TimecodeValue parseTimecode(String input, {int fps = 25}) {
  _validateFrameRate(fps);
  final text = input.trim();
  final match = RegExp(r'^(\d{2,}):(\d{2}):(\d{2}):(\d{2})$').firstMatch(text);
  if (match == null) {
    throw FormatException('Invalid timecode "$input". Use HH:MM:SS:FF.');
  }
  final hours = int.parse(match.group(1)!);
  final minutes = int.parse(match.group(2)!);
  final seconds = int.parse(match.group(3)!);
  final frames = int.parse(match.group(4)!);
  if (minutes > 59 || seconds > 59) {
    throw const FormatException(
      'Timecode minutes and seconds must be between 00 and 59.',
    );
  }
  if (frames >= fps) {
    throw FormatException(
      'Timecode frames must be between 00 and ${fps - 1} for $fps fps.',
    );
  }
  final totalFrames = ((hours * 60 + minutes) * 60 + seconds) * fps + frames;
  return TimecodeValue(
    hours: hours,
    minutes: minutes,
    seconds: seconds,
    frames: frames,
    framesPerSecond: fps,
    totalFrames: totalFrames,
    secondsValue: totalFrames / fps,
  );
}

String _formatSecondsNumber(double value) {
  if (value == value.roundToDouble()) return value.toInt().toString();
  var text = value.toStringAsFixed(3);
  text = text.replaceFirst(RegExp(r'0+$'), '');
  if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  return text;
}

class TimecodeScreen extends StatefulWidget {
  const TimecodeScreen({super.key});

  @override
  State<TimecodeScreen> createState() => _TimecodeScreenState();
}

class _TimecodeScreenState extends State<TimecodeScreen> {
  final _inputController = TextEditingController(text: '3661.52');
  int _fps = 25;
  String _mode = 'toTimecode';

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
      '$_fps fps',
      _mode == 'toTimecode' ? 'Seconds to timecode' : 'Timecode to seconds',
    ];
    if (_mode == 'toTimecode') {
      final seconds = double.tryParse(input);
      if (seconds == null) {
        error = 'Enter seconds as a number.';
      } else {
        try {
          output = secondsToTimecode(seconds, fps: _fps);
          final totalFrames = (seconds * _fps).round();
          details.add('Total frames: $totalFrames');
          details.add('Frame rate: $_fps fps (non-drop)');
          statusInfo = ['$_fps fps', output];
        } on ArgumentError catch (exception) {
          error = '${exception.message}';
        }
      }
    } else {
      try {
        final timecode = parseTimecode(input, fps: _fps);
        output = _formatSecondsNumber(timecode.secondsValue);
        details.add('Total frames: ${timecode.totalFrames}');
        details.add(
          'Components: ${timecode.hours}h ${timecode.minutes}m '
          '${timecode.seconds}s ${timecode.frames}f',
        );
        statusInfo = ['$_fps fps', '${timecode.totalFrames} frames'];
      } on FormatException catch (exception) {
        error = exception.message;
      } on ArgumentError catch (exception) {
        error = '${exception.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Timecode Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert between seconds and non-drop HH:MM:SS:FF timecode at '
            '24, 25, 30, or 60 frames per second.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _mode,
                  decoration: const InputDecoration(
                    labelText: 'Conversion mode',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'toTimecode',
                      child: Text('Seconds → Timecode'),
                    ),
                    DropdownMenuItem(
                      value: 'fromTimecode',
                      child: Text('Timecode → Seconds'),
                    ),
                  ],
                  onChanged: (value) {
                    final mode = value ?? 'toTimecode';
                    setState(() {
                      _mode = mode;
                      _inputController.text = mode == 'toTimecode'
                          ? '3661.52'
                          : '01:01:01:13';
                    });
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: _fps,
                  decoration: const InputDecoration(
                    labelText: 'Frame rate',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: timecodeFrameRates
                      .map(
                        (fps) => DropdownMenuItem(
                          value: fps,
                          child: Text('$fps fps'),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _fps = value ?? 25),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _inputController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: _mode == 'toTimecode' ? 'Seconds' : 'Timecode',
              hintText: _mode == 'toTimecode'
                  ? 'Example: 3661.52'
                  : 'Example: 01:01:01:13',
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
                          'Converted timecode',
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
