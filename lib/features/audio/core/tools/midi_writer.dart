import 'dart:convert';
import 'dart:typed_data';

import '../../../developer_tools/csv_json/csv_json_screen.dart'
    show parseCsvRows;

class MidiNoteInput {
  const MidiNoteInput({
    required this.track,
    required this.trackName,
    required this.channel,
    required this.note,
    required this.velocity,
    required this.startSeconds,
    required this.durationSeconds,
    required this.program,
  });

  final int track;
  final String? trackName;
  final int channel;
  final int note;
  final int velocity;
  final double startSeconds;
  final double durationSeconds;
  final int program;
}

class MidiWriteResult {
  const MidiWriteResult({
    required this.bytes,
    required this.noteCount,
    required this.noteTrackCount,
    required this.ticksPerQuarter,
    required this.tempoBpm,
    required this.durationSeconds,
  });

  final Uint8List bytes;
  final int noteCount;
  final int noteTrackCount;
  final int ticksPerQuarter;
  final double tempoBpm;
  final double durationSeconds;

  int get totalTrackCount => noteTrackCount + 1;

  String get durationLabel => '${durationSeconds.toStringAsFixed(2)} s';
}

const int _midiWriterMaxCsvLength = 1000000;
const int _midiWriterMaxNotes = 10000;
const double _midiWriterMaxSeconds = 3600;

int _readMidiWriterInt(String value, String label) {
  final parsed = int.tryParse(value.trim());
  if (parsed == null) {
    throw FormatException('$label must be an integer.');
  }
  return parsed;
}

double _readMidiWriterDouble(String value, String label) {
  final parsed = double.tryParse(value.trim());
  if (parsed == null || !parsed.isFinite) {
    throw FormatException('$label must be a finite number.');
  }
  return parsed;
}

/// Parses a MIDI note number or scientific pitch name (for example C4 or F#3).
int parseMidiWriterNote(String input) {
  final trimmed = input.trim();
  final numeric = int.tryParse(trimmed);
  if (numeric != null) {
    if (numeric < 0 || numeric > 127) {
      throw const FormatException('MIDI note must be between 0 and 127.');
    }
    return numeric;
  }
  final normalized = trimmed.replaceAll('♯', '#').replaceAll('♭', 'b');
  final match = RegExp(r'^([A-Ga-g])([#b]?)(-?\d+)$').firstMatch(normalized);
  if (match == null) {
    throw FormatException('Invalid MIDI note "$input".');
  }
  const semitones = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11};
  final letter = match.group(1)!.toUpperCase();
  final accidental = match.group(2)!;
  final octave = int.parse(match.group(3)!);
  var note = (octave + 1) * 12 + semitones[letter]!;
  if (accidental == '#') note += 1;
  if (accidental == 'b') note -= 1;
  if (note < 0 || note > 127) {
    throw const FormatException('MIDI note must be between 0 and 127.');
  }
  return note;
}

Map<String, int> _midiWriterHeaders(List<String> headerRow) {
  final headers = <String, int>{};
  for (var index = 0; index < headerRow.length; index++) {
    final name = headerRow[index].trim().toLowerCase();
    if (name.isNotEmpty) headers[name] = index;
  }
  final hasNote =
      headers.containsKey('note') ||
      headers.containsKey('midi_note') ||
      headers.containsKey('note_number') ||
      headers.containsKey('note_name');
  if (!hasNote) {
    throw const FormatException(
      'CSV header must include a note or note_name column.',
    );
  }
  final hasStart =
      headers.containsKey('start_seconds') || headers.containsKey('start_tick');
  if (!hasStart) {
    throw const FormatException(
      'CSV header must include start_seconds or start_tick.',
    );
  }
  return headers;
}

String? _midiWriterCell(
  List<String> row,
  Map<String, int> headers,
  List<String> names,
) {
  for (final name in names) {
    final index = headers[name];
    if (index != null && index < row.length) {
      final value = row[index].trim();
      if (value.isNotEmpty) return value;
    }
  }
  return null;
}

List<MidiNoteInput> parseMidiNoteCsv(
  String csv, {
  int ticksPerQuarter = 480,
  double tempoBpm = 120,
}) {
  if (csv.length > _midiWriterMaxCsvLength) {
    throw ArgumentError(
      'CSV input must be at most $_midiWriterMaxCsvLength characters.',
    );
  }
  if (ticksPerQuarter < 1 || ticksPerQuarter > 32767) {
    throw ArgumentError('Ticks per quarter must be between 1 and 32767.');
  }
  if (!tempoBpm.isFinite || tempoBpm < 20 || tempoBpm > 400) {
    throw ArgumentError('Tempo must be between 20 and 400 BPM.');
  }
  final normalized = csv
      .replaceFirst('\uFEFF', '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) {
    throw const FormatException('CSV input is empty.');
  }
  final rows = parseCsvRows(normalized);
  if (rows.isEmpty) {
    throw const FormatException('CSV input is empty.');
  }
  final headers = _midiWriterHeaders(rows.first);
  if (rows.length < 2) {
    throw const FormatException('CSV contains no note rows.');
  }
  final secondsPerTick = 60.0 / (ticksPerQuarter * tempoBpm);
  final notes = <MidiNoteInput>[];
  for (var rowIndex = 1; rowIndex < rows.length; rowIndex++) {
    final row = rows[rowIndex];
    if (row.every((cell) => cell.trim().isEmpty)) continue;
    if (notes.length >= _midiWriterMaxNotes) {
      throw ArgumentError(
        'CSV must contain at most $_midiWriterMaxNotes notes.',
      );
    }
    final noteRaw = _midiWriterCell(row, headers, [
      'note',
      'midi_note',
      'note_number',
      'note_name',
    ]);
    if (noteRaw == null) {
      throw FormatException('Row $rowIndex is missing a note value.');
    }
    final note = parseMidiWriterNote(noteRaw);
    final velocityRaw = _midiWriterCell(row, headers, ['velocity']);
    final velocity = velocityRaw == null
        ? 100
        : _readMidiWriterInt(velocityRaw, 'Velocity on row $rowIndex');
    if (velocity < 1 || velocity > 127) {
      throw FormatException(
        'Velocity on row $rowIndex must be between 1 and 127.',
      );
    }
    final channelRaw = _midiWriterCell(row, headers, ['channel']);
    final channel = channelRaw == null
        ? 1
        : _readMidiWriterInt(channelRaw, 'Channel on row $rowIndex');
    if (channel < 1 || channel > 16) {
      throw FormatException(
        'Channel on row $rowIndex must be between 1 and 16.',
      );
    }
    final trackRaw = _midiWriterCell(row, headers, ['track']);
    final track = trackRaw == null
        ? 0
        : _readMidiWriterInt(trackRaw, 'Track on row $rowIndex');
    if (track < 0 || track > 255) {
      throw FormatException(
        'Track on row $rowIndex must be between 0 and 255.',
      );
    }
    final programRaw = _midiWriterCell(row, headers, ['program']);
    final program = programRaw == null
        ? 0
        : _readMidiWriterInt(programRaw, 'Program on row $rowIndex');
    if (program < 0 || program > 127) {
      throw FormatException(
        'Program on row $rowIndex must be between 0 and 127.',
      );
    }
    final trackName = _midiWriterCell(row, headers, ['track_name']);
    if (trackName != null && trackName.length > 128) {
      throw FormatException(
        'Track name on row $rowIndex must be at most 128 characters.',
      );
    }
    double? startSeconds;
    int? startTicks;
    final startSecondsRaw = _midiWriterCell(row, headers, ['start_seconds']);
    if (startSecondsRaw != null) {
      startSeconds = _readMidiWriterDouble(
        startSecondsRaw,
        'Start seconds on row $rowIndex',
      );
    } else {
      final startTicksRaw = _midiWriterCell(row, headers, ['start_tick']);
      if (startTicksRaw == null) {
        throw FormatException('Row $rowIndex is missing a start time.');
      }
      startTicks = _readMidiWriterInt(
        startTicksRaw,
        'Start tick on row $rowIndex',
      );
      startSeconds = startTicks * secondsPerTick;
    }
    if (startSeconds < 0) {
      throw FormatException(
        'Start time on row $rowIndex must not be negative.',
      );
    }
    double? durationSeconds;
    final durationSecondsRaw = _midiWriterCell(row, headers, [
      'duration_seconds',
    ]);
    if (durationSecondsRaw != null) {
      durationSeconds = _readMidiWriterDouble(
        durationSecondsRaw,
        'Duration seconds on row $rowIndex',
      );
    } else {
      final endSecondsRaw = _midiWriterCell(row, headers, ['end_seconds']);
      if (endSecondsRaw != null) {
        final endSeconds = _readMidiWriterDouble(
          endSecondsRaw,
          'End seconds on row $rowIndex',
        );
        durationSeconds = endSeconds - startSeconds;
      } else {
        final durationTicksRaw = _midiWriterCell(row, headers, [
          'duration_ticks',
        ]);
        if (durationTicksRaw != null) {
          final durationTicks = _readMidiWriterInt(
            durationTicksRaw,
            'Duration ticks on row $rowIndex',
          );
          durationSeconds = durationTicks * secondsPerTick;
        } else {
          final endTicksRaw = _midiWriterCell(row, headers, ['end_tick']);
          if (endTicksRaw != null && startTicks != null) {
            final endTicks = _readMidiWriterInt(
              endTicksRaw,
              'End tick on row $rowIndex',
            );
            durationSeconds = (endTicks - startTicks) * secondsPerTick;
          }
        }
      }
    }
    if (durationSeconds == null || durationSeconds <= 0) {
      throw FormatException(
        'Duration on row $rowIndex must be greater than zero.',
      );
    }
    if (startSeconds + durationSeconds > _midiWriterMaxSeconds) {
      throw FormatException(
        'Note events on row $rowIndex exceed the 3600-second limit.',
      );
    }
    notes.add(
      MidiNoteInput(
        track: track,
        trackName: trackName,
        channel: channel,
        note: note,
        velocity: velocity,
        startSeconds: startSeconds,
        durationSeconds: durationSeconds,
        program: program,
      ),
    );
  }
  if (notes.isEmpty) {
    throw const FormatException('CSV contains no note rows.');
  }
  return notes;
}

List<int> _encodeMidiVlq(int value) {
  var remaining = value;
  final bytes = <int>[remaining & 0x7F];
  remaining >>= 7;
  while (remaining > 0) {
    bytes.insert(0, (remaining & 0x7F) | 0x80);
    remaining >>= 7;
  }
  return bytes;
}

class _MidiOutEvent {
  const _MidiOutEvent(this.tick, this.priority, this.data);

  final int tick;
  final int priority;
  final List<int> data;
}

List<int> _encodeMidiTrackChunk(List<_MidiOutEvent> events) {
  events.sort((first, second) {
    final byTick = first.tick.compareTo(second.tick);
    return byTick != 0 ? byTick : first.priority.compareTo(second.priority);
  });
  final data = <int>[];
  var previousTick = 0;
  for (final event in events) {
    final delta = event.tick - previousTick;
    data.addAll(_encodeMidiVlq(delta));
    data.addAll(event.data);
    previousTick = event.tick;
  }
  return [
    ...'MTrk'.codeUnits,
    (data.length >> 24) & 0xFF,
    (data.length >> 16) & 0xFF,
    (data.length >> 8) & 0xFF,
    data.length & 0xFF,
    ...data,
  ];
}

List<int> _buildMidiWriterNoteTrack(
  List<MidiNoteInput> notes, {
  required int ticksPerQuarter,
  required double tempoBpm,
}) {
  final events = <_MidiOutEvent>[];
  var maxTick = 0;
  var trackName = '';
  for (final note in notes) {
    if (trackName.isEmpty &&
        note.trackName != null &&
        note.trackName!.trim().isNotEmpty) {
      trackName = note.trackName!.trim();
    }
  }
  if (trackName.isNotEmpty) {
    final nameBytes = utf8.encode(trackName);
    events.add(
      _MidiOutEvent(0, 0, [
        0xFF,
        0x03,
        ..._encodeMidiVlq(nameBytes.length),
        ...nameBytes,
      ]),
    );
  }
  final ticksPerSecond = ticksPerQuarter * tempoBpm / 60.0;
  final sortedNotes = List<MidiNoteInput>.from(notes)
    ..sort((first, second) {
      final byStart = first.startSeconds.compareTo(second.startSeconds);
      if (byStart != 0) return byStart;
      final byChannel = first.channel.compareTo(second.channel);
      return byChannel != 0 ? byChannel : first.note.compareTo(second.note);
    });
  final lastPrograms = <int, int>{};
  for (final note in sortedNotes) {
    final startTick = (note.startSeconds * ticksPerSecond).round();
    final durationTick = (note.durationSeconds * ticksPerSecond).round();
    final endTick = startTick + (durationTick < 1 ? 1 : durationTick);
    if (startTick > maxTick) maxTick = startTick;
    if (endTick > maxTick) maxTick = endTick;
    final previousProgram = lastPrograms[note.channel];
    if (previousProgram == null || previousProgram != note.program) {
      events.add(
        _MidiOutEvent(startTick, 1, [0xC0 | (note.channel - 1), note.program]),
      );
      lastPrograms[note.channel] = note.program;
    }
    events.add(
      _MidiOutEvent(startTick, 3, [
        0x90 | (note.channel - 1),
        note.note,
        note.velocity,
      ]),
    );
    events.add(
      _MidiOutEvent(endTick, 2, [0x80 | (note.channel - 1), note.note, 0]),
    );
  }
  events.add(_MidiOutEvent(maxTick, 4, [0xFF, 0x2F, 0x00]));
  return _encodeMidiTrackChunk(events);
}

/// Converts parsed note records into a format 1 Standard MIDI File.
MidiWriteResult midiNotesToFile(
  List<MidiNoteInput> notes, {
  int ticksPerQuarter = 480,
  double tempoBpm = 120,
}) {
  if (notes.isEmpty) {
    throw const FormatException('At least one note is required.');
  }
  if (notes.length > _midiWriterMaxNotes) {
    throw ArgumentError('At most $_midiWriterMaxNotes notes can be written.');
  }
  if (ticksPerQuarter < 1 || ticksPerQuarter > 32767) {
    throw ArgumentError('Ticks per quarter must be between 1 and 32767.');
  }
  if (!tempoBpm.isFinite || tempoBpm < 20 || tempoBpm > 400) {
    throw ArgumentError('Tempo must be between 20 and 400 BPM.');
  }
  final grouped = <int, List<MidiNoteInput>>{};
  var maxEnd = 0.0;
  for (final note in notes) {
    if (note.channel < 1 || note.channel > 16) {
      throw ArgumentError('MIDI channel must be between 1 and 16.');
    }
    if (note.note < 0 || note.note > 127) {
      throw ArgumentError('MIDI note must be between 0 and 127.');
    }
    if (note.velocity < 1 || note.velocity > 127) {
      throw ArgumentError('MIDI velocity must be between 1 and 127.');
    }
    if (note.program < 0 || note.program > 127) {
      throw ArgumentError('MIDI program must be between 0 and 127.');
    }
    if (!note.startSeconds.isFinite ||
        !note.durationSeconds.isFinite ||
        note.startSeconds < 0 ||
        note.durationSeconds <= 0) {
      throw ArgumentError('MIDI note timings must be finite and valid.');
    }
    if (note.track < 0 || note.track > 255) {
      throw ArgumentError('MIDI track index must be between 0 and 255.');
    }
    final end = note.startSeconds + note.durationSeconds;
    if (end > _midiWriterMaxSeconds) {
      throw ArgumentError('MIDI note timings exceed the 3600-second limit.');
    }
    if (end > maxEnd) maxEnd = end;
    grouped.putIfAbsent(note.track, () => []).add(note);
  }
  final trackIndices = grouped.keys.toList()..sort();
  final tempoMicroseconds = (60000000.0 / tempoBpm).round();
  if (tempoMicroseconds > 0xFFFFFF || tempoMicroseconds < 1) {
    throw ArgumentError('Tempo cannot be represented in a MIDI tempo event.');
  }
  final tempoEvents = <_MidiOutEvent>[
    _MidiOutEvent(0, 0, [
      0xFF,
      0x51,
      0x03,
      (tempoMicroseconds >> 16) & 0xFF,
      (tempoMicroseconds >> 8) & 0xFF,
      tempoMicroseconds & 0xFF,
    ]),
    const _MidiOutEvent(0, 1, [0xFF, 0x2F, 0x00]),
  ];
  final chunks = <List<int>>[
    _encodeMidiTrackChunk(tempoEvents),
    for (final trackIndex in trackIndices)
      _buildMidiWriterNoteTrack(
        grouped[trackIndex]!,
        ticksPerQuarter: ticksPerQuarter,
        tempoBpm: tempoBpm,
      ),
  ];
  final totalTracks = chunks.length;
  final bytes = <int>[
    ...'MThd'.codeUnits,
    0,
    0,
    0,
    6,
    0,
    1,
    (totalTracks >> 8) & 0xFF,
    totalTracks & 0xFF,
    (ticksPerQuarter >> 8) & 0xFF,
    ticksPerQuarter & 0xFF,
    for (final chunk in chunks) ...chunk,
  ];
  return MidiWriteResult(
    bytes: Uint8List.fromList(bytes),
    noteCount: notes.length,
    noteTrackCount: trackIndices.length,
    ticksPerQuarter: ticksPerQuarter,
    tempoBpm: tempoBpm,
    durationSeconds: maxEnd,
  );
}

/// Parses CSV note events and writes a format 1 Standard MIDI File.
MidiWriteResult midiCsvToMidi(
  String csv, {
  int ticksPerQuarter = 480,
  double tempoBpm = 120,
}) {
  final notes = parseMidiNoteCsv(
    csv,
    ticksPerQuarter: ticksPerQuarter,
    tempoBpm: tempoBpm,
  );
  return midiNotesToFile(
    notes,
    ticksPerQuarter: ticksPerQuarter,
    tempoBpm: tempoBpm,
  );
}
