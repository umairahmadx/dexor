import 'dart:math' as math;
import 'dart:typed_data';

import 'midi_csv.dart';

enum MidiWaveform { sine, triangle, sawtooth, square }

extension MidiWaveformLabel on MidiWaveform {
  String get label {
    switch (this) {
      case MidiWaveform.sine:
        return 'Sine';
      case MidiWaveform.triangle:
        return 'Triangle';
      case MidiWaveform.sawtooth:
        return 'Sawtooth';
      case MidiWaveform.square:
        return 'Square';
    }
  }
}

class MidiWavResult {
  const MidiWavResult({
    required this.bytes,
    required this.noteCount,
    required this.durationSeconds,
    required this.sampleRate,
    required this.waveform,
  });

  final Uint8List bytes;
  final int noteCount;
  final double durationSeconds;
  final int sampleRate;
  final MidiWaveform waveform;

  int get channels => 1;
  int get bitsPerSample => 16;

  String get durationLabel => '${durationSeconds.toStringAsFixed(2)} s';
}

const int _midiWavMaxSamples = 8000000;
const int _midiWavMaxNoteSteps = 20000000;

double _midiWaveSample(MidiWaveform waveform, double phase) {
  switch (waveform) {
    case MidiWaveform.sine:
      return math.sin(2 * math.pi * phase);
    case MidiWaveform.triangle:
      return phase < 0.5 ? 4 * phase - 1 : 3 - 4 * phase;
    case MidiWaveform.sawtooth:
      return 2 * phase - 1;
    case MidiWaveform.square:
      return phase < 0.5 ? 1 : -1;
  }
}

Uint8List _buildMidiWavBytes(Float64List samples, int sampleRate) {
  final dataSize = samples.length * 2;
  final bytes = Uint8List(44 + dataSize);
  final header = ByteData.sublistView(bytes);
  void writeAscii(int offset, String text) {
    for (var index = 0; index < text.length; index++) {
      bytes[offset + index] = text.codeUnitAt(index);
    }
  }

  writeAscii(0, 'RIFF');
  header.setUint32(4, 36 + dataSize, Endian.little);
  writeAscii(8, 'WAVE');
  writeAscii(12, 'fmt ');
  header.setUint32(16, 16, Endian.little);
  header.setUint16(20, 1, Endian.little);
  header.setUint16(22, 1, Endian.little);
  header.setUint32(24, sampleRate, Endian.little);
  header.setUint32(28, sampleRate * 2, Endian.little);
  header.setUint16(32, 2, Endian.little);
  header.setUint16(34, 16, Endian.little);
  writeAscii(36, 'data');
  header.setUint32(40, dataSize, Endian.little);
  for (var index = 0; index < samples.length; index++) {
    final clamped = samples[index].clamp(-1.0, 1.0);
    header.setInt16(44 + index * 2, (clamped * 32767.0).round(), Endian.little);
  }
  return bytes;
}

/// Renders the note events of a Standard MIDI File into mono 16-bit PCM WAV.
MidiWavResult renderMidiToWav(
  List<int> midiBytes, {
  int sampleRate = 44100,
  MidiWaveform waveform = MidiWaveform.sine,
  double gain = 0.8,
  double tailSeconds = 0.25,
}) {
  if (sampleRate < 8000 || sampleRate > 96000) {
    throw ArgumentError('Sample rate must be between 8000 and 96000 Hz.');
  }
  if (!gain.isFinite || gain <= 0 || gain > 1) {
    throw ArgumentError('Gain must be greater than 0 and at most 1.');
  }
  if (!tailSeconds.isFinite || tailSeconds < 0 || tailSeconds > 10) {
    throw ArgumentError('Tail length must be between 0 and 10 seconds.');
  }
  final midi = parseMidiCsv(midiBytes);
  if (midi.notes.isEmpty) {
    throw const FormatException('MIDI file contains no notes to render.');
  }
  var maxEnd = 0.0;
  for (final note in midi.notes) {
    if (note.endSeconds > maxEnd) maxEnd = note.endSeconds;
  }
  final totalDuration = maxEnd + tailSeconds;
  if (totalDuration <= 0) {
    throw const FormatException('MIDI file has no audible duration.');
  }
  final sampleCount = (totalDuration * sampleRate).ceil();
  if (sampleCount > _midiWavMaxSamples) {
    throw ArgumentError(
      'Rendered audio is too long; reduce the sample rate or MIDI length.',
    );
  }
  var totalNoteSteps = 0;
  for (final note in midi.notes) {
    final start = (note.startSeconds * sampleRate)
        .round()
        .clamp(0, sampleCount)
        .toInt();
    final end = (note.endSeconds * sampleRate)
        .round()
        .clamp(0, sampleCount)
        .toInt();
    if (end > start) totalNoteSteps += end - start;
  }
  if (totalNoteSteps > _midiWavMaxNoteSteps) {
    throw ArgumentError(
      'MIDI file is too dense to render at this sample rate.',
    );
  }
  final mixed = Float64List(sampleCount);
  for (final note in midi.notes) {
    final start = (note.startSeconds * sampleRate)
        .round()
        .clamp(0, sampleCount)
        .toInt();
    final end = (note.endSeconds * sampleRate)
        .round()
        .clamp(0, sampleCount)
        .toInt();
    final noteSamples = end - start;
    if (noteSamples <= 0) continue;
    final frequency = 440.0 * math.pow(2.0, (note.note - 69) / 12.0).toDouble();
    final increment = frequency / sampleRate;
    final amplitude = (note.velocity / 127.0) * gain;
    final attack = math.min(
      noteSamples ~/ 2,
      math.max(1, (0.004 * sampleRate).round()),
    );
    final release = math.min(
      noteSamples ~/ 2,
      math.max(1, (0.03 * sampleRate).round()),
    );
    var phase = 0.0;
    for (var index = 0; index < noteSamples; index++) {
      var envelope = 1.0;
      if (index < attack) {
        envelope *= index / attack;
      }
      final remaining = noteSamples - 1 - index;
      if (remaining < release) {
        envelope *= remaining / release;
      }
      final value = _midiWaveSample(waveform, phase) * amplitude * envelope;
      mixed[start + index] += value;
      phase += increment;
      if (phase >= 1) phase -= phase.floorToDouble();
    }
  }
  final bytes = _buildMidiWavBytes(mixed, sampleRate);
  return MidiWavResult(
    bytes: bytes,
    noteCount: midi.notes.length,
    durationSeconds: sampleCount / sampleRate,
    sampleRate: sampleRate,
    waveform: waveform,
  );
}
