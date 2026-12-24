import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

void _requirePositive(double value, String label) {
  if (!value.isFinite || value <= 0) {
    throw FormatException('$label must be a positive number.');
  }
}

void _requireNonNegative(double value, String label) {
  if (!value.isFinite || value < 0) {
    throw FormatException('$label must be zero or a positive number.');
  }
}

String _formatDecimal(double value) {
  final rounded = (value * 10).round() / 10;
  if ((rounded - rounded.roundToDouble()).abs() < 1e-9) {
    return rounded.round().toString();
  }
  return rounded.toStringAsFixed(1);
}

/// Formats a bitrate value in kbps without trailing unit text.
String formatKbps(double kbps) {
  if (!kbps.isFinite || kbps < 0) {
    throw ArgumentError('Bitrate must be finite and non-negative.');
  }
  return _formatDecimal(kbps);
}

/// Formats a size in megabytes without trailing unit text.
String formatMegabytes(double megabytes) {
  if (!megabytes.isFinite || megabytes < 0) {
    throw ArgumentError('Size must be finite and non-negative.');
  }
  return _formatDecimal(megabytes);
}

/// Formats a duration in seconds as `HH:MM:SS`.
String formatVideoDuration(double seconds) {
  if (!seconds.isFinite || seconds <= 0) {
    throw ArgumentError('Duration must be finite and positive.');
  }
  final total = seconds.round();
  final hours = total ~/ 3600;
  final minutes = (total % 3600) ~/ 60;
  final remaining = total % 60;
  return '${hours.toString().padLeft(2, '0')}:'
      '${minutes.toString().padLeft(2, '0')}:'
      '${remaining.toString().padLeft(2, '0')}';
}

/// An estimated video encoding budget using decimal megabytes.
class VideoEncodingEstimate {
  const VideoEncodingEstimate({
    required this.durationSeconds,
    required this.videoKbps,
    required this.audioKbps,
  });

  final double durationSeconds;
  final double videoKbps;
  final double audioKbps;

  double get totalKbps => videoKbps + audioKbps;
  double get sizeMb => totalKbps * durationSeconds / 8000;

  String get videoLabel => '${formatKbps(videoKbps)} kbps';
  String get audioLabel => '${formatKbps(audioKbps)} kbps';
  String get totalLabel => '${formatKbps(totalKbps)} kbps';
  String get sizeLabel => '${formatMegabytes(sizeMb)} MB';
  String get durationLabel => formatVideoDuration(durationSeconds);
}

/// Estimates video bitrate from a target file size and duration.
VideoEncodingEstimate estimateVideoFromSize({
  required double durationSeconds,
  required double targetSizeMb,
  required double audioKbps,
}) {
  _requirePositive(durationSeconds, 'Duration');
  _requirePositive(targetSizeMb, 'Target size');
  _requireNonNegative(audioKbps, 'Audio bitrate');
  final totalKbps = targetSizeMb * 8000 / durationSeconds;
  final videoKbps = totalKbps - audioKbps;
  if (videoKbps <= 0) {
    throw const FormatException(
      'Target size is too small for the audio bitrate and duration.',
    );
  }
  return VideoEncodingEstimate(
    durationSeconds: durationSeconds,
    videoKbps: videoKbps,
    audioKbps: audioKbps,
  );
}

/// Estimates file size from video and audio bitrates and duration.
VideoEncodingEstimate estimateVideoFromBitrate({
  required double durationSeconds,
  required double videoKbps,
  required double audioKbps,
}) {
  _requirePositive(durationSeconds, 'Duration');
  _requirePositive(videoKbps, 'Video bitrate');
  _requireNonNegative(audioKbps, 'Audio bitrate');
  return VideoEncodingEstimate(
    durationSeconds: durationSeconds,
    videoKbps: videoKbps,
    audioKbps: audioKbps,
  );
}

class VideoBitrateCalculatorScreen extends StatefulWidget {
  const VideoBitrateCalculatorScreen({super.key});

  @override
  State<VideoBitrateCalculatorScreen> createState() =>
      _VideoBitrateCalculatorScreenState();
}

class _VideoBitrateCalculatorScreenState
    extends State<VideoBitrateCalculatorScreen> {
  final _durationController = TextEditingController(text: '600');
  final _audioController = TextEditingController(text: '128');
  final _sizeController = TextEditingController(text: '500');
  final _videoController = TextEditingController(text: '5000');
  bool _targetSizeMode = true;

  @override
  void dispose() {
    _durationController.dispose();
    _audioController.dispose();
    _sizeController.dispose();
    _videoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    VideoEncodingEstimate? estimate;
    var error = '';
    try {
      final duration = double.tryParse(_durationController.text.trim());
      final audio = double.tryParse(_audioController.text.trim());
      if (duration == null || audio == null) {
        throw const FormatException('Enter valid numeric values.');
      }
      if (_targetSizeMode) {
        final size = double.tryParse(_sizeController.text.trim());
        if (size == null) {
          throw const FormatException('Enter a valid numeric target size.');
        }
        estimate = estimateVideoFromSize(
          durationSeconds: duration,
          targetSizeMb: size,
          audioKbps: audio,
        );
      } else {
        final video = double.tryParse(_videoController.text.trim());
        if (video == null) {
          throw const FormatException('Enter a valid numeric video bitrate.');
        }
        estimate = estimateVideoFromBitrate(
          durationSeconds: duration,
          videoKbps: video,
          audioKbps: audio,
        );
      }
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Video Bitrate Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Estimate video bitrate from a target file size, or estimate file '
            'size from a target video bitrate and audio bitrate.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('From target size')),
              ButtonSegment(value: false, label: Text('From video bitrate')),
            ],
            selected: {_targetSizeMode},
            onSelectionChanged: (selection) =>
                setState(() => _targetSizeMode = selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _durationController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Duration (seconds)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _audioController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Audio bitrate (kbps)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          if (_targetSizeMode)
            TextField(
              controller: _sizeController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Target size (MB)',
                border: OutlineInputBorder(),
              ),
            )
          else
            TextField(
              controller: _videoController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Video bitrate (kbps)',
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
                          'Video bitrate estimate',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(
                        text: estimate == null
                            ? ''
                            : [
                                'Video: ${estimate.videoLabel}',
                                'Audio: ${estimate.audioLabel}',
                                'Total: ${estimate.totalLabel}',
                                'Size: ${estimate.sizeLabel}',
                                'Duration: ${estimate.durationLabel}',
                              ].join('\n'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (estimate != null) ...[
                    _VideoBitrateRow(
                      label: 'Video bitrate',
                      value: estimate.videoLabel,
                    ),
                    _VideoBitrateRow(
                      label: 'Audio bitrate',
                      value: estimate.audioLabel,
                    ),
                    _VideoBitrateRow(
                      label: 'Total bitrate',
                      value: estimate.totalLabel,
                    ),
                    _VideoBitrateRow(
                      label: 'Estimated file size',
                      value: estimate.sizeLabel,
                    ),
                    _VideoBitrateRow(
                      label: 'Duration',
                      value: estimate.durationLabel,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'File sizes use decimal megabytes (1 MB = 1,000,000 bytes) and '
            'exclude container overhead.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _VideoBitrateRow extends StatelessWidget {
  const _VideoBitrateRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 148,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
        ],
      ),
    );
  }
}
