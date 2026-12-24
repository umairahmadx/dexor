import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class TempoDivision {
  const TempoDivision({required this.name, required this.beats});

  final String name;
  final double beats;

  double delayMilliseconds(double bpm) => beats * 60000 / bpm;
  double delayFrequencyHz(double bpm) => bpm / (60 * beats);
  int delaySamples(double bpm, double sampleRate) =>
      (delayMilliseconds(bpm) / 1000 * sampleRate).round();
}

const List<TempoDivision> tempoDivisions = [
  TempoDivision(name: '1/1', beats: 4),
  TempoDivision(name: '1/2', beats: 2),
  TempoDivision(name: '1/2D', beats: 3),
  TempoDivision(name: '1/2T', beats: 4 / 3),
  TempoDivision(name: '1/4', beats: 1),
  TempoDivision(name: '1/4D', beats: 1.5),
  TempoDivision(name: '1/4T', beats: 2 / 3),
  TempoDivision(name: '1/8', beats: 0.5),
  TempoDivision(name: '1/8D', beats: 0.75),
  TempoDivision(name: '1/8T', beats: 1 / 3),
  TempoDivision(name: '1/16', beats: 0.25),
  TempoDivision(name: '1/16D', beats: 0.375),
  TempoDivision(name: '1/16T', beats: 1 / 6),
  TempoDivision(name: '1/32', beats: 0.125),
];

class TempoDelayRow {
  const TempoDelayRow({
    required this.division,
    required this.delayMilliseconds,
    required this.frequencyHz,
    required this.samples,
  });

  final TempoDivision division;
  final double delayMilliseconds;
  final double frequencyHz;
  final int samples;

  String get delayLabel => '${delayMilliseconds.toStringAsFixed(2)} ms';
  String get frequencyLabel => '${frequencyHz.toStringAsFixed(2)} Hz';
  String get samplesLabel => '$samples samples';
}

/// Builds synced delay/lfo values for common note divisions at [bpm].
List<TempoDelayRow> buildTempoDelayTable(
  double bpm, {
  double sampleRate = 44100,
}) {
  if (!bpm.isFinite || bpm <= 0) {
    throw ArgumentError('BPM must be a positive finite number.');
  }
  if (!sampleRate.isFinite || sampleRate <= 0) {
    throw ArgumentError('Sample rate must be a positive finite number.');
  }
  return [
    for (final division in tempoDivisions)
      TempoDelayRow(
        division: division,
        delayMilliseconds: division.delayMilliseconds(bpm),
        frequencyHz: division.delayFrequencyHz(bpm),
        samples: division.delaySamples(bpm, sampleRate),
      ),
  ];
}

/// Formats a delay table as aligned monospace-friendly text.
String formatTempoDelayTable(List<TempoDelayRow> rows) {
  final buffer = StringBuffer();
  for (final row in rows) {
    buffer.writeln(
      '${row.division.name.padRight(6)}'
      '${row.delayLabel.padLeft(12)}'
      '${row.frequencyLabel.padLeft(11)}'
      '${row.samplesLabel.padLeft(15)}',
    );
  }
  return buffer.toString().trimRight();
}

/// Estimates BPM from tap timestamps in milliseconds.
double bpmFromTapIntervals(List<int> tapTimestampsMs) {
  if (tapTimestampsMs.length < 2) {
    throw ArgumentError('At least two taps are required to estimate BPM.');
  }
  for (var index = 1; index < tapTimestampsMs.length; index++) {
    if (tapTimestampsMs[index] <= tapTimestampsMs[index - 1]) {
      throw ArgumentError('Tap timestamps must be strictly increasing.');
    }
  }
  final intervals = tapTimestampsMs.length - 1;
  final elapsed = tapTimestampsMs.last - tapTimestampsMs.first;
  return 60000 * intervals / elapsed;
}

class TempoDelayCalculatorScreen extends StatefulWidget {
  const TempoDelayCalculatorScreen({super.key});

  @override
  State<TempoDelayCalculatorScreen> createState() =>
      _TempoDelayCalculatorScreenState();
}

class _TempoDelayCalculatorScreenState
    extends State<TempoDelayCalculatorScreen> {
  final _bpmController = TextEditingController(text: '120');
  final _sampleRateController = TextEditingController(text: '44100');
  final List<int> _tapTimes = [];

  @override
  void dispose() {
    _bpmController.dispose();
    _sampleRateController.dispose();
    super.dispose();
  }

  void _tap() {
    final now = DateTime.now().millisecondsSinceEpoch;
    setState(() {
      if (_tapTimes.isNotEmpty && now - _tapTimes.last > 2000) {
        _tapTimes.clear();
      }
      _tapTimes.add(now);
      if (_tapTimes.length > 8) {
        _tapTimes.removeAt(0);
      }
      if (_tapTimes.length >= 2) {
        final bpm = bpmFromTapIntervals(_tapTimes);
        final text = bpm.toStringAsFixed(1);
        _bpmController.text = text.endsWith('.0')
            ? text.substring(0, text.length - 2)
            : text;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var rows = const <TempoDelayRow>[];
    var error = '';
    final bpmText = _bpmController.text.trim();
    final sampleRateText = _sampleRateController.text.trim();
    if (bpmText.isNotEmpty && sampleRateText.isNotEmpty) {
      try {
        final bpm = double.tryParse(bpmText);
        if (bpm == null) {
          throw const FormatException('Enter a valid BPM value.');
        }
        final sampleRate = double.tryParse(sampleRateText);
        if (sampleRate == null) {
          throw const FormatException('Enter a valid sample rate in Hz.');
        }
        rows = buildTempoDelayTable(bpm, sampleRate: sampleRate);
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    final output = rows.isEmpty ? '' : formatTempoDelayTable(rows);
    return Scaffold(
      appBar: AppBar(title: const Text('Tempo & Delay Calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert tempo in BPM into synced delay times in milliseconds, '
            'LFO rates in Hz, and sample counts for common note divisions.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _bpmController,
                  onChanged: (_) => setState(() {}),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: const TextStyle(fontFamily: 'monospace'),
                  decoration: const InputDecoration(
                    labelText: 'BPM',
                    helperText: 'Tempo in beats per minute.',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: FilledButton.tonalIcon(
                  onPressed: _tap,
                  icon: const Icon(Icons.touch_app),
                  label: const Text('Tap tempo'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _sampleRateController,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Sample rate (Hz)',
              helperText: 'Audio sample rate used for delay sample counts.',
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
                          'Delay times',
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
                    maxLines: 18,
                    hint: 'Synced delay values will appear here',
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
