import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const List<String> midiPitchClasses = [
  'C',
  'C#',
  'D',
  'D#',
  'E',
  'F',
  'F#',
  'G',
  'G#',
  'A',
  'A#',
  'B',
];

void _validateA4(double a4Hz) {
  if (!a4Hz.isFinite || a4Hz <= 0) {
    throw ArgumentError('A4 reference frequency must be positive and finite.');
  }
}

void _validateMidi(int midi) {
  if (midi < 0 || midi > 127) {
    throw ArgumentError('MIDI note must be between 0 (C-1) and 127 (G9).');
  }
}

/// Musical note details derived from a MIDI note number.
class MidiNoteDetails {
  const MidiNoteDetails({
    required this.midi,
    required this.name,
    required this.frequency,
    required this.octave,
    required this.pitchClass,
    required this.a4Hz,
  });

  final int midi;
  final String name;
  final double frequency;
  final int octave;
  final String pitchClass;
  final double a4Hz;

  String get frequencyLabel => '${frequency.toStringAsFixed(2)} Hz';
}

/// A frequency matched to its nearest equal-tempered MIDI note.
class FrequencyNoteMatch {
  const FrequencyNoteMatch({required this.note, required this.cents});

  final MidiNoteDetails note;
  final double cents;

  String get centsLabel {
    final rounded = cents.abs() < 0.05 ? 0.0 : cents;
    final sign = rounded >= 0 ? '+' : '';
    return '$sign${rounded.toStringAsFixed(1)} cents';
  }
}

/// Converts a MIDI note number (0-127) to its equal-tempered frequency.
double midiNoteFrequency(int midi, {double a4Hz = 440}) {
  _validateMidi(midi);
  _validateA4(a4Hz);
  return (a4Hz * math.pow(2, (midi - 69) / 12)).toDouble();
}

/// Returns scientific pitch notation for a MIDI note number.
String midiNoteName(int midi) {
  _validateMidi(midi);
  final octave = midi ~/ 12 - 1;
  return '${midiPitchClasses[midi % 12]}$octave';
}

/// Parses scientific pitch notation such as `A4`, `C#4`, or `Bb3` to MIDI.
int midiNoteNumberFromName(String name) {
  final trimmed = name.trim();
  final match = RegExp(r'^([A-Ga-g])([#b♯♭]?)(-?\d+)$').firstMatch(trimmed);
  if (match == null) {
    throw FormatException(
      'Invalid note name "$name". Use e.g. C4, F#3, or Bb5.',
    );
  }
  const basePitch = <String, int>{
    'C': 0,
    'D': 2,
    'E': 4,
    'F': 5,
    'G': 7,
    'A': 9,
    'B': 11,
  };
  final letter = match.group(1)!.toUpperCase();
  final accidentalRaw = match.group(2)!;
  final accidental = accidentalRaw == '#' || accidentalRaw == '♯'
      ? 1
      : accidentalRaw == 'b' || accidentalRaw == '♭'
      ? -1
      : 0;
  final octave = int.parse(match.group(3)!);
  final midi = (octave + 1) * 12 + basePitch[letter]! + accidental;
  if (midi < 0 || midi > 127) {
    throw FormatException(
      'Note "$name" is outside the MIDI range (C-1 to G9).',
    );
  }
  return midi;
}

/// Builds note details from a MIDI note number.
MidiNoteDetails midiNoteFromNumber(int midi, {double a4Hz = 440}) {
  final frequency = midiNoteFrequency(midi, a4Hz: a4Hz);
  return MidiNoteDetails(
    midi: midi,
    name: midiNoteName(midi),
    frequency: frequency,
    octave: midi ~/ 12 - 1,
    pitchClass: midiPitchClasses[midi % 12],
    a4Hz: a4Hz,
  );
}

/// Builds note details from scientific pitch notation.
MidiNoteDetails midiNoteFromName(String name, {double a4Hz = 440}) {
  return midiNoteFromNumber(midiNoteNumberFromName(name), a4Hz: a4Hz);
}

/// Finds the nearest equal-tempered note and its cents deviation for [hz].
FrequencyNoteMatch midiNoteFromFrequency(double hz, {double a4Hz = 440}) {
  if (!hz.isFinite || hz <= 0) {
    throw ArgumentError('Frequency must be positive and finite.');
  }
  _validateA4(a4Hz);
  final exactMidi = 69 + 12 * (math.log(hz / a4Hz) / math.ln2);
  final nearest = exactMidi.round();
  if (nearest < 0 || nearest > 127) {
    throw ArgumentError(
      'Frequency is outside the MIDI note range (C-1 to G9).',
    );
  }
  return FrequencyNoteMatch(
    note: midiNoteFromNumber(nearest, a4Hz: a4Hz),
    cents: (exactMidi - nearest) * 100,
  );
}

class MidiNoteConverterScreen extends StatefulWidget {
  const MidiNoteConverterScreen({super.key});

  @override
  State<MidiNoteConverterScreen> createState() =>
      _MidiNoteConverterScreenState();
}

class _MidiNoteConverterScreenState extends State<MidiNoteConverterScreen> {
  final _inputController = TextEditingController(text: 'A4');
  final _tuningController = TextEditingController(text: '440');
  String _mode = 'note';

  @override
  void dispose() {
    _inputController.dispose();
    _tuningController.dispose();
    super.dispose();
  }

  void _switchMode(String mode) {
    if (mode == _mode) return;
    setState(() {
      _mode = mode;
      _inputController.text = switch (mode) {
        'note' => 'A4',
        'midi' => '69',
        _ => '440',
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rawInput = _inputController.text.trim();
    MidiNoteDetails? details;
    FrequencyNoteMatch? match;
    double? inputHz;
    var error = '';
    if (rawInput.isNotEmpty) {
      try {
        final tuningText = _tuningController.text.trim();
        final tuning = double.tryParse(tuningText);
        if (tuning == null) {
          throw const FormatException(
            'Enter a valid A4 tuning frequency in Hz.',
          );
        }
        if (_mode == 'note') {
          details = midiNoteFromName(rawInput, a4Hz: tuning);
        } else if (_mode == 'midi') {
          final midi = int.tryParse(rawInput);
          if (midi == null) {
            throw const FormatException(
              'Enter an integer MIDI note number from 0 to 127.',
            );
          }
          details = midiNoteFromNumber(midi, a4Hz: tuning);
        } else {
          final hz = double.tryParse(rawInput);
          if (hz == null) {
            throw const FormatException(
              'Enter a valid frequency in Hz, such as 440.',
            );
          }
          inputHz = hz;
          match = midiNoteFromFrequency(hz, a4Hz: tuning);
          details = match.note;
        }
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    final inputLabel = switch (_mode) {
      'note' => 'Note name',
      'midi' => 'MIDI note number',
      _ => 'Frequency (Hz)',
    };
    final inputHelper = switch (_mode) {
      'note' => 'Scientific pitch notation, e.g. A4, C#4, or Bb3.',
      'midi' => 'Integer from 0 (C-1) to 127 (G9).',
      _ => 'Positive frequency such as 440 or 261.63.',
    };
    return Scaffold(
      appBar: AppBar(title: const Text('MIDI Note Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert between musical note names, MIDI note numbers, and '
            'equal-tempered frequencies with configurable A4 tuning.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'note', label: Text('Note')),
              ButtonSegment(value: 'midi', label: Text('MIDI')),
              ButtonSegment(value: 'hz', label: Text('Hz')),
            ],
            selected: {_mode},
            onSelectionChanged: (selection) => _switchMode(selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _inputController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: inputLabel,
              helperText: inputHelper,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _tuningController,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'A4 reference (Hz)',
              helperText: 'Concert pitch reference; 440 Hz by default.',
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
                  Text(
                    'Note details',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (details != null) ...[
                    _detailRow(theme, 'Note', details.name),
                    _detailRow(theme, 'MIDI number', '${details.midi}'),
                    _detailRow(theme, 'Frequency', details.frequencyLabel),
                    _detailRow(theme, 'Octave', '${details.octave}'),
                    _detailRow(theme, 'Pitch class', details.pitchClass),
                    if (match != null && inputHz != null) ...[
                      _detailRow(theme, 'Cents offset', match.centsLabel),
                      _detailRow(
                        theme,
                        'Input frequency',
                        '${inputHz.toStringAsFixed(2)} Hz',
                      ),
                    ],
                    _detailRow(
                      theme,
                      'A4 reference',
                      '${details.a4Hz.toStringAsFixed(2)} Hz',
                    ),
                  ] else
                    Text(
                      'Enter a value to see note details.',
                      style: theme.textTheme.bodyMedium,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const ToolStatusBar(info: ['MIDI note and frequency conversion']),
        ],
      ),
    );
  }

  Widget _detailRow(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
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
              style: theme.textTheme.bodyMedium?.copyWith(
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
