import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int defaultSnowflakeEpochMs = 1288834974657;
const int _snowflakeMaxDelta = (1 << 41) - 1;
const int _snowflakeMaxDateTimeMs = 8640000000000000;

void _validateSnowflakeEpoch(int epochMs) {
  if (epochMs < 0 || epochMs > _snowflakeMaxDateTimeMs) {
    throw ArgumentError(
      'Epoch must be a non-negative Unix timestamp in milliseconds.',
    );
  }
}

void _validateSnowflakeFields({
  required int datacenterId,
  required int workerId,
  required int sequence,
}) {
  if (datacenterId < 0 || datacenterId > 31) {
    throw ArgumentError('Datacenter ID must be between 0 and 31.');
  }
  if (workerId < 0 || workerId > 31) {
    throw ArgumentError('Worker ID must be between 0 and 31.');
  }
  if (sequence < 0 || sequence > 4095) {
    throw ArgumentError('Sequence must be between 0 and 4095.');
  }
}

/// Encodes a 64-bit Twitter-style Snowflake ID.
int encodeSnowflakeId({
  required int timestampMs,
  int datacenterId = 0,
  int workerId = 0,
  int sequence = 0,
  int epochMs = defaultSnowflakeEpochMs,
}) {
  _validateSnowflakeEpoch(epochMs);
  _validateSnowflakeFields(
    datacenterId: datacenterId,
    workerId: workerId,
    sequence: sequence,
  );
  if (timestampMs < epochMs) {
    throw const FormatException(
      'Timestamp is before the configured Snowflake epoch.',
    );
  }
  final delta = timestampMs - epochMs;
  if (delta > _snowflakeMaxDelta) {
    throw ArgumentError(
      'Timestamp is too far after the epoch for a 41-bit field.',
    );
  }
  return (((delta << 5) | datacenterId) << 5 | workerId) << 12 | sequence;
}

class SnowflakeDecoded {
  const SnowflakeDecoded({
    required this.id,
    required this.timestampMs,
    required this.timestampUtc,
    required this.datacenterId,
    required this.workerId,
    required this.sequence,
    required this.epochMs,
  });

  final int id;
  final int timestampMs;
  final DateTime timestampUtc;
  final int datacenterId;
  final int workerId;
  final int sequence;
  final int epochMs;

  String get timestampIso => timestampUtc.toIso8601String();
  String get hexId => '0x${id.toRadixString(16)}';
}

SnowflakeDecoded decodeSnowflakeId(
  int id, {
  int epochMs = defaultSnowflakeEpochMs,
}) {
  _validateSnowflakeEpoch(epochMs);
  if (id < 0) {
    throw const FormatException(
      'Snowflake ID must be a non-negative 64-bit integer.',
    );
  }
  final sequence = id & 0xFFF;
  final workerId = (id >> 12) & 0x1F;
  final datacenterId = (id >> 17) & 0x1F;
  final delta = id >> 22;
  final timestampMs = epochMs + delta;
  if (timestampMs > _snowflakeMaxDateTimeMs) {
    throw const FormatException('Decoded timestamp is out of range.');
  }
  final timestampUtc = DateTime.fromMillisecondsSinceEpoch(
    timestampMs,
    isUtc: true,
  );
  return SnowflakeDecoded(
    id: id,
    timestampMs: timestampMs,
    timestampUtc: timestampUtc,
    datacenterId: datacenterId,
    workerId: workerId,
    sequence: sequence,
    epochMs: epochMs,
  );
}

/// Generates sequential Snowflake IDs, incrementing the sequence per millisecond.
class SnowflakeGenerator {
  SnowflakeGenerator({
    this.epochMs = defaultSnowflakeEpochMs,
    this.datacenterId = 0,
    this.workerId = 0,
    int Function()? clock,
  }) : _clock = clock ?? (() => DateTime.now().millisecondsSinceEpoch) {
    _validateSnowflakeEpoch(epochMs);
    _validateSnowflakeFields(
      datacenterId: datacenterId,
      workerId: workerId,
      sequence: 0,
    );
  }

  final int epochMs;
  final int datacenterId;
  final int workerId;
  final int Function() _clock;
  int _lastTimestamp = -1;
  int _sequence = 0;

  int nextId({int? timestampMs}) {
    var now = timestampMs ?? _clock();
    if (_lastTimestamp >= 0 && now < _lastTimestamp) {
      throw StateError('Clock moved backwards; refusing to generate IDs.');
    }
    if (now == _lastTimestamp) {
      _sequence = (_sequence + 1) & 0xFFF;
      if (_sequence == 0) {
        now = _lastTimestamp + 1;
      }
    } else {
      _sequence = 0;
    }
    _lastTimestamp = now;
    return encodeSnowflakeId(
      timestampMs: now,
      datacenterId: datacenterId,
      workerId: workerId,
      sequence: _sequence,
      epochMs: epochMs,
    );
  }
}

class SnowflakeIdScreen extends StatefulWidget {
  const SnowflakeIdScreen({super.key});

  @override
  State<SnowflakeIdScreen> createState() => _SnowflakeIdScreenState();
}

class _SnowflakeIdScreenState extends State<SnowflakeIdScreen> {
  final _epochController = TextEditingController(
    text: '$defaultSnowflakeEpochMs',
  );
  final _datacenterController = TextEditingController(text: '0');
  final _workerController = TextEditingController(text: '1');
  final _sequenceController = TextEditingController(text: '0');
  final _timestampController = TextEditingController();
  final _decodeController = TextEditingController(text: '1741610183685185539');
  bool _generate = true;

  @override
  void dispose() {
    _epochController.dispose();
    _datacenterController.dispose();
    _workerController.dispose();
    _sequenceController.dispose();
    _timestampController.dispose();
    _decodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    SnowflakeDecoded? decoded;
    var generatedId = 0;
    var error = '';
    final epoch = int.tryParse(_epochController.text.trim());
    if (epoch == null) {
      error = 'Epoch must be an integer.';
    } else {
      try {
        if (_generate) {
          final datacenter = int.tryParse(_datacenterController.text.trim());
          final worker = int.tryParse(_workerController.text.trim());
          final sequence = int.tryParse(_sequenceController.text.trim());
          if (datacenter == null) {
            throw const FormatException('Datacenter ID must be an integer.');
          }
          if (worker == null) {
            throw const FormatException('Worker ID must be an integer.');
          }
          if (sequence == null) {
            throw const FormatException('Sequence must be an integer.');
          }
          final timestampText = _timestampController.text.trim();
          final timestamp = timestampText.isEmpty
              ? DateTime.now().millisecondsSinceEpoch
              : int.tryParse(timestampText);
          if (timestamp == null) {
            throw const FormatException(
              'Timestamp must be an integer Unix time in milliseconds.',
            );
          }
          generatedId = encodeSnowflakeId(
            timestampMs: timestamp,
            datacenterId: datacenter,
            workerId: worker,
            sequence: sequence,
            epochMs: epoch,
          );
          decoded = decodeSnowflakeId(generatedId, epochMs: epoch);
        } else {
          final id = int.tryParse(_decodeController.text.trim());
          if (id == null) {
            throw const FormatException('Snowflake ID must be an integer.');
          }
          decoded = decodeSnowflakeId(id, epochMs: epoch);
        }
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    final report = decoded == null
        ? ''
        : 'ID: ${decoded.id}\nHex: ${decoded.hexId}\n'
              'Timestamp: ${decoded.timestampIso}\n'
              'Datacenter: ${decoded.datacenterId}\n'
              'Worker: ${decoded.workerId}\n'
              'Sequence: ${decoded.sequence}\n'
              'Epoch (ms): ${decoded.epochMs}';
    return Scaffold(
      appBar: AppBar(title: const Text('Snowflake ID Generator & Decoder')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate or inspect Twitter-style 64-bit Snowflake IDs with a '
            '41-bit millisecond timestamp, 5-bit datacenter and worker IDs, '
            'and a 12-bit sequence number.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Generate')),
              ButtonSegment(value: false, label: Text('Decode')),
            ],
            selected: {_generate},
            onSelectionChanged: (selection) =>
                setState(() => _generate = selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _epochController,
            onChanged: (_) => setState(() {}),
            keyboardType: TextInputType.number,
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Epoch (ms)',
              helperText: 'Default Twitter epoch: 1288834974657.',
              border: OutlineInputBorder(),
            ),
          ),
          if (_generate) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _datacenterController,
                    onChanged: (_) => setState(() {}),
                    keyboardType: TextInputType.number,
                    style: const TextStyle(fontFamily: 'monospace'),
                    decoration: const InputDecoration(
                      labelText: 'Datacenter ID (0–31)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _workerController,
                    onChanged: (_) => setState(() {}),
                    keyboardType: TextInputType.number,
                    style: const TextStyle(fontFamily: 'monospace'),
                    decoration: const InputDecoration(
                      labelText: 'Worker ID (0–31)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _sequenceController,
              onChanged: (_) => setState(() {}),
              keyboardType: TextInputType.number,
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                labelText: 'Sequence (0–4095)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _timestampController,
              onChanged: (_) => setState(() {}),
              keyboardType: TextInputType.number,
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                labelText: 'Timestamp (ms, optional)',
                helperText: 'Leave blank to use the current time.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () {
                setState(() {
                  _timestampController.text = DateTime.now()
                      .millisecondsSinceEpoch
                      .toString();
                });
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Generate Snowflake ID'),
            ),
          ] else ...[
            const SizedBox(height: 12),
            TextField(
              controller: _decodeController,
              onChanged: (_) => setState(() {}),
              keyboardType: TextInputType.number,
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                labelText: 'Snowflake ID',
                border: OutlineInputBorder(),
              ),
            ),
          ],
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
                          _generate
                              ? 'Generated Snowflake ID'
                              : 'Decoded Snowflake ID',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (decoded == null)
                    Text(
                      'Enter valid Snowflake parameters to see the result.',
                      style: theme.textTheme.bodyMedium,
                    )
                  else ...[
                    if (_generate)
                      SelectableText(
                        '$generatedId',
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    _detailRow(theme, 'ID', '${decoded.id}'),
                    _detailRow(theme, 'Hex', decoded.hexId),
                    _detailRow(theme, 'Timestamp', decoded.timestampIso),
                    _detailRow(theme, 'Unix ms', '${decoded.timestampMs}'),
                    _detailRow(theme, 'Datacenter', '${decoded.datacenterId}'),
                    _detailRow(theme, 'Worker', '${decoded.workerId}'),
                    _detailRow(theme, 'Sequence', '${decoded.sequence}'),
                    _detailRow(theme, 'Epoch (ms)', '${decoded.epochMs}'),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
