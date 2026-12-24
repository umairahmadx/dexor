import 'dart:typed_data';

import 'midi_csv.dart';
import 'midi_writer.dart';

class MidiTransposeResult {
  const MidiTransposeResult({
    required this.bytes,
    required this.noteCount,
    required this.skippedNotes,
    required this.semitones,
    required this.durationSeconds,
    required this.tempoBpm,
    required this.ticksPerQuarter,
  });

  final Uint8List bytes;
  final int noteCount;
  final int skippedNotes;
  final int semitones;
  final double durationSeconds;
  final double tempoBpm;
  final int ticksPerQuarter;

  String get durationLabel => '${durationSeconds.toStringAsFixed(2)} s';
  String get semitoneLabel => semitones > 0 ? '+$semitones' : '$semitones';
}

/// Transposes all in-range notes of a MIDI file by [semitones].
///
/// Notes that would fall outside the MIDI range 0–127 are skipped and counted.
MidiTransposeResult transposeMidi(
  List<int> midiBytes, {
  required int semitones,
  double tempoBpm = 120,
  int ticksPerQuarter = 480,
}) {
  if (semitones < -48 || semitones > 48) {
    throw ArgumentError('Semitones must be between -48 and 48.');
  }
  final midi = parseMidiCsv(midiBytes);
  if (midi.notes.isEmpty) {
    throw const FormatException('MIDI file contains no notes to transpose.');
  }
  final notes = <MidiNoteInput>[];
  var skippedNotes = 0;
  for (final note in midi.notes) {
    final shifted = note.note + semitones;
    if (shifted < 0 || shifted > 127) {
      skippedNotes++;
      continue;
    }
    final duration = note.endSeconds - note.startSeconds;
    notes.add(
      MidiNoteInput(
        track: note.track,
        trackName: note.trackName,
        channel: note.channel,
        note: shifted,
        velocity: note.velocity,
        startSeconds: note.startSeconds,
        durationSeconds: duration > 0 ? duration : 0.001,
        program: note.program,
      ),
    );
  }
  if (notes.isEmpty) {
    throw const FormatException('No notes remain after transposition.');
  }
  final written = midiNotesToFile(
    notes,
    ticksPerQuarter: ticksPerQuarter,
    tempoBpm: tempoBpm,
  );
  return MidiTransposeResult(
    bytes: written.bytes,
    noteCount: written.noteCount,
    skippedNotes: skippedNotes,
    semitones: semitones,
    durationSeconds: written.durationSeconds,
    tempoBpm: tempoBpm,
    ticksPerQuarter: ticksPerQuarter,
  );
}
