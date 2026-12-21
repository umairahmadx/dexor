import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const fileSizeUnits = ['B', 'KB', 'MB', 'GB', 'TB'];
const transferSpeedUnits = [
  'bps',
  'Kbps',
  'Mbps',
  'Gbps',
  'B/s',
  'KB/s',
  'MB/s',
];

String _trimFixed(double value, int decimals) {
  var text = value.toStringAsFixed(decimals);
  if (text.contains('.')) {
    text = text.replaceFirst(RegExp(r'0+$'), '');
    text = text.replaceFirst(RegExp(r'\.$'), '');
  }
  return text;
}

double fileSizeToBytes(double value, String unit) {
  if (!value.isFinite || value < 0) {
    throw ArgumentError('File size must be a non-negative number.');
  }
  return switch (unit) {
    'B' => value,
    'KB' => value * 1024,
    'MB' => value * 1024 * 1024,
    'GB' => value * 1024 * 1024 * 1024,
    'TB' => value * 1024 * 1024 * 1024 * 1024,
    _ => throw ArgumentError('Unknown file size unit: $unit'),
  };
}

double transferSpeedToBitsPerSecond(double value, String unit) {
  if (!value.isFinite || value <= 0) {
    throw ArgumentError('Transfer speed must be greater than 0.');
  }
  return switch (unit) {
    'bps' => value,
    'Kbps' => value * 1000,
    'Mbps' => value * 1000 * 1000,
    'Gbps' => value * 1000 * 1000 * 1000,
    'B/s' => value * 8,
    'KB/s' => value * 8 * 1024,
    'MB/s' => value * 8 * 1024 * 1024,
    _ => throw ArgumentError('Unknown speed unit: $unit'),
  };
}

String formatTransferDuration(double seconds) {
  if (!seconds.isFinite || seconds < 0) {
    throw ArgumentError('Time must be a non-negative finite number.');
  }
  if (seconds == 0) return '0 sec';
  if (seconds < 1) {
    final milliseconds = seconds * 1000;
    if (milliseconds < 1) return '< 1 ms';
    return '${_trimFixed(milliseconds, 1)} ms';
  }
  if (seconds < 60) {
    return '${_trimFixed(seconds, 2)} sec';
  }
  var totalSeconds = seconds.round();
  final days = totalSeconds ~/ 86400;
  totalSeconds %= 86400;
  final hours = totalSeconds ~/ 3600;
  totalSeconds %= 3600;
  final minutes = totalSeconds ~/ 60;
  final remainingSeconds = totalSeconds % 60;
  final parts = <String>[];
  if (days > 0) parts.add('${days}d');
  if (hours > 0) parts.add('${hours}h');
  if (minutes > 0) parts.add('${minutes}m');
  if (remainingSeconds > 0 || parts.isEmpty) {
    parts.add('${remainingSeconds}s');
  }
  return parts.join(' ');
}

class TransferTimeResult {
  const TransferTimeResult({
    required this.sizeBytes,
    required this.speedBitsPerSecond,
    required this.seconds,
    required this.timeLabel,
  });

  final double sizeBytes;
  final double speedBitsPerSecond;
  final double seconds;
  final String timeLabel;

  String get report => [
    'Estimated time: $timeLabel',
    'Total seconds: ${seconds.toStringAsFixed(2)}',
    'Size in bytes: ${_trimFixed(sizeBytes, 0)}',
    'Speed in bits/s: ${_trimFixed(speedBitsPerSecond, 0)}',
  ].join('\n');
}

TransferTimeResult calculateTransferTime({
  required double fileSize,
  required String sizeUnit,
  required double speed,
  required String speedUnit,
}) {
  final bytes = fileSizeToBytes(fileSize, sizeUnit);
  final bitsPerSecond = transferSpeedToBitsPerSecond(speed, speedUnit);
  final seconds = bytes * 8 / bitsPerSecond;
  if (!seconds.isFinite || seconds > 1e15) {
    throw ArgumentError('Transfer time is too large.');
  }
  return TransferTimeResult(
    sizeBytes: bytes,
    speedBitsPerSecond: bitsPerSecond,
    seconds: seconds,
    timeLabel: formatTransferDuration(seconds),
  );
}

class DownloadTimeScreen extends StatefulWidget {
  const DownloadTimeScreen({super.key});

  @override
  State<DownloadTimeScreen> createState() => _DownloadTimeScreenState();
}

class _DownloadTimeScreenState extends State<DownloadTimeScreen> {
  final _sizeController = TextEditingController(text: '1');
  final _speedController = TextEditingController(text: '100');
  String _sizeUnit = 'GB';
  String _speedUnit = 'Mbps';

  @override
  void dispose() {
    _sizeController.dispose();
    _speedController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    TransferTimeResult? result;
    var error = '';
    final sizeText = _sizeController.text.trim();
    final speedText = _speedController.text.trim();
    if (sizeText.isNotEmpty && speedText.isNotEmpty) {
      final fileSize = double.tryParse(sizeText);
      final speed = double.tryParse(speedText);
      if (fileSize == null || speed == null) {
        error = 'Enter valid numeric file size and speed values.';
      } else {
        try {
          result = calculateTransferTime(
            fileSize: fileSize,
            sizeUnit: _sizeUnit,
            speed: speed,
            speedUnit: _speedUnit,
          );
        } on ArgumentError catch (exception) {
          error = '${exception.message}';
        }
      }
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Download Time Calculator'),
        actions: [
          if (result != null) CopyButton(text: result.report, label: 'Result'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Estimate how long a download or upload takes from a file size and '
            'transfer speed.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _sizeController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'File size',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 120,
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _sizeUnit,
                  decoration: const InputDecoration(
                    labelText: 'Size unit',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final unit in fileSizeUnits)
                      DropdownMenuItem(value: unit, child: Text(unit)),
                  ],
                  onChanged: (value) {
                    setState(() => _sizeUnit = value ?? 'GB');
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _speedController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Speed',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 120,
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _speedUnit,
                  decoration: const InputDecoration(
                    labelText: 'Speed unit',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final unit in transferSpeedUnits)
                      DropdownMenuItem(value: unit, child: Text(unit)),
                  ],
                  onChanged: (value) {
                    setState(() => _speedUnit = value ?? 'Mbps');
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'File sizes use 1024-based units; network speeds use decimal bit '
            'rates and 1024-based byte rates.',
            style: theme.textTheme.bodySmall,
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
            ),
          ],
          if (result != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _DownloadRow(
                      label: 'Estimated time',
                      value: result.timeLabel,
                    ),
                    _DownloadRow(
                      label: 'Total seconds',
                      value: result.seconds.toStringAsFixed(2),
                    ),
                    _DownloadRow(
                      label: 'Size in bytes',
                      value: _trimFixed(result.sizeBytes, 0),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DownloadRow extends StatelessWidget {
  const _DownloadRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );
  }
}
