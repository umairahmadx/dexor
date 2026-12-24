import 'dart:convert';

class MidiCsvNote {
  const MidiCsvNote({
    required this.track,
    required this.trackName,
    required this.channel,
    required this.note,
    required this.velocity,
    required this.startTick,
    required this.endTick,
    required this.startSeconds,
    required this.endSeconds,
    required this.program,
  });

  final int track;
  final String? trackName;
  final int channel;
  final int note;
  final int velocity;
  final int startTick;
  final int endTick;
  final double startSeconds;
  final double endSeconds;
  final int program;

  String get noteName => midiCsvNoteName(note);
  int get durationTicks => endTick - startTick;
  double get durationSeconds => endSeconds - startSeconds;
}

class MidiCsvResult {
  const MidiCsvResult({
    required this.format,
    required this.trackCount,
    required this.notes,
    required this.csv,
    required this.isSmpte,
    required this.ticksPerQuarter,
    required this.smpteFramesPerSecond,
    required this.smpteTicksPerFrame,
  });

  final int format;
  final int trackCount;
  final List<MidiCsvNote> notes;
  final String csv;
  final bool isSmpte;
  final int? ticksPerQuarter;
  final double? smpteFramesPerSecond;
  final int? smpteTicksPerFrame;

  String get divisionLabel {
    if (isSmpte) {
      final fpsValue = smpteFramesPerSecond;
      final fps = fpsValue == null
          ? '?'
          : fpsValue == fpsValue.roundToDouble()
          ? '${fpsValue.round()}'
          : fpsValue.toStringAsFixed(2);
      return 'SMPTE $fps fps, $smpteTicksPerFrame ticks/frame';
    }
    return '$ticksPerQuarter PPQ';
  }
}

String midiCsvNoteName(int note) {
  if (note < 0 || note > 127) {
    throw ArgumentError('MIDI note must be between 0 and 127.');
  }
  const names = [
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
  final octave = note ~/ 12 - 1;
  return '${names[note % 12]}$octave';
}

String _csvField(Object? value) {
  final text = value == null ? '' : '$value';
  if (text.contains(',') ||
      text.contains('"') ||
      text.contains('\n') ||
      text.contains('\r')) {
    return '"${text.replaceAll('"', '""')}"';
  }
  return text;
}

const String midiCsvHeader =
    'track,track_name,channel,note,note_name,velocity,start_tick,end_tick,'
    'duration_ticks,start_seconds,end_seconds,duration_seconds,program';

/// Formats note records as CSV with six-decimal second timings.
String midiNotesToCsv(List<MidiCsvNote> notes, {bool includeHeader = true}) {
  final lines = <String>[if (includeHeader) midiCsvHeader];
  for (final note in notes) {
    final fields = <Object?>[
      note.track,
      note.trackName ?? '',
      note.channel,
      note.note,
      note.noteName,
      note.velocity,
      note.startTick,
      note.endTick,
      note.durationTicks,
      note.startSeconds.toStringAsFixed(6),
      note.endSeconds.toStringAsFixed(6),
      note.durationSeconds.toStringAsFixed(6),
      note.program,
    ];
    lines.add(fields.map(_csvField).join(','));
  }
  if (lines.isEmpty) return '';
  return '${lines.join('\n')}\n';
}

const int _midiCsvMaxBytes = 2 * 1024 * 1024;

class _MidiCsvTempo {
  const _MidiCsvTempo(this.tick, this.microsecondsPerQuarter, this.order);

  final int tick;
  final int microsecondsPerQuarter;
  final int order;
}

class _MidiCsvRawNote {
  const _MidiCsvRawNote({
    required this.track,
    required this.channel,
    required this.note,
    required this.velocity,
    required this.startTick,
    required this.endTick,
    required this.program,
  });

  final int track;
  final int channel;
  final int note;
  final int velocity;
  final int startTick;
  final int endTick;
  final int program;
}

class _ActiveMidiNote {
  const _ActiveMidiNote({
    required this.channel,
    required this.note,
    required this.velocity,
    required this.startTick,
    required this.program,
  });

  final int channel;
  final int note;
  final int velocity;
  final int startTick;
  final int program;
}

class _ParsedMidiTrack {
  _ParsedMidiTrack({
    required this.name,
    required this.notes,
    required this.tempos,
  });

  String? name;
  final List<_MidiCsvRawNote> notes;
  final List<_MidiCsvTempo> tempos;
}

class _MidiDivision {
  const _MidiDivision({
    required this.isSmpte,
    required this.ticksPerQuarter,
    required this.framesPerSecond,
    required this.ticksPerFrame,
  });

  final bool isSmpte;
  final int ticksPerQuarter;
  final double framesPerSecond;
  final int ticksPerFrame;

  double get ticksPerSecond => framesPerSecond * ticksPerFrame;
}

String _decodeMidiCsvText(List<int> bytes) {
  try {
    final decoded = utf8.decode(bytes);
    if (!decoded.contains('\uFFFD')) return decoded;
  } on FormatException {
    // Legacy MIDI text often uses Latin-1.
  }
  return latin1.decode(bytes);
}

(int, int) _readMidiCsvVlq(List<int> data, int offset) {
  var position = offset;
  var value = 0;
  for (var count = 0; count < 4; count++) {
    if (position >= data.length) {
      throw const FormatException(
        'Truncated variable-length quantity in MIDI track.',
      );
    }
    final byte = data[position++];
    value = (value << 7) | (byte & 0x7F);
    if ((byte & 0x80) == 0) return (value, position);
  }
  throw const FormatException('MIDI variable-length quantity exceeds 4 bytes.');
}

int _readMidiCsvUint16(List<int> bytes, int offset) =>
    (bytes[offset] << 8) | bytes[offset + 1];

int _readMidiCsvUint32(List<int> bytes, int offset) =>
    (bytes[offset] << 24) |
    (bytes[offset + 1] << 16) |
    (bytes[offset + 2] << 8) |
    bytes[offset + 3];

_ParsedMidiTrack _parseMidiCsvTrack(
  List<int> data, {
  required int trackIndex,
  required int orderStart,
}) {
  final notes = <_MidiCsvRawNote>[];
  final tempos = <_MidiCsvTempo>[];
  final active = <_ActiveMidiNote>[];
  var position = 0;
  var tick = 0;
  var runningStatus = 0;
  var tempoOrder = orderStart;
  String? trackName;
  final programsByChannel = <int, int>{};

  void closeActiveNote(int channel, int noteNumber, int endTick) {
    final index = active.indexWhere(
      (item) => item.channel == channel && item.note == noteNumber,
    );
    if (index < 0) return;
    final started = active.removeAt(index);
    notes.add(
      _MidiCsvRawNote(
        track: trackIndex,
        channel: started.channel,
        note: started.note,
        velocity: started.velocity,
        startTick: started.startTick,
        endTick: endTick,
        program: started.program,
      ),
    );
  }

  while (position < data.length) {
    final (delta, afterDelta) = _readMidiCsvVlq(data, position);
    position = afterDelta;
    tick += delta;
    if (position >= data.length) {
      throw FormatException('Truncated MIDI event in track $trackIndex.');
    }
    final first = data[position++];
    final int status;
    int? firstData;
    if (first >= 0x80) {
      status = first;
    } else {
      if (runningStatus == 0) {
        throw FormatException(
          'Running status used before a status byte in track $trackIndex.',
        );
      }
      status = runningStatus;
      firstData = first;
    }

    if (status < 0xF0) {
      runningStatus = status;
      final type = status & 0xF0;
      final channel = (status & 0x0F) + 1;
      int readDataByte() {
        final int byte;
        final pending = firstData;
        if (pending != null) {
          byte = pending;
          firstData = null;
        } else {
          if (position >= data.length) {
            throw FormatException(
              'Truncated MIDI channel message in track $trackIndex.',
            );
          }
          byte = data[position++];
        }
        if (byte > 0x7F) {
          throw FormatException(
            'Invalid MIDI data byte 0x${byte.toRadixString(16).padLeft(2, '0')} '
            'in track $trackIndex.',
          );
        }
        return byte;
      }

      switch (type) {
        case 0x80:
          final noteNumber = readDataByte();
          readDataByte();
          closeActiveNote(channel, noteNumber, tick);
        case 0x90:
          final noteNumber = readDataByte();
          final velocity = readDataByte();
          if (velocity == 0) {
            closeActiveNote(channel, noteNumber, tick);
          } else {
            active.add(
              _ActiveMidiNote(
                channel: channel,
                note: noteNumber,
                velocity: velocity,
                startTick: tick,
                program: programsByChannel[channel] ?? 0,
              ),
            );
          }
        case 0xA0:
          readDataByte();
          readDataByte();
        case 0xB0:
          readDataByte();
          readDataByte();
        case 0xC0:
          programsByChannel[channel] = readDataByte();
        case 0xD0:
          readDataByte();
        case 0xE0:
          readDataByte();
          readDataByte();
        default:
          throw FormatException(
            'Unsupported MIDI channel message in track $trackIndex.',
          );
      }
      continue;
    }

    if (status == 0xFF) {
      if (position >= data.length) {
        throw FormatException('Truncated meta event in track $trackIndex.');
      }
      final metaType = data[position++];
      final (length, afterLength) = _readMidiCsvVlq(data, position);
      position = afterLength;
      if (position + length > data.length) {
        throw FormatException(
          'Truncated meta event data in track $trackIndex.',
        );
      }
      final payload = data.sublist(position, position + length);
      position += length;
      if (metaType == 0x03) {
        if (trackName == null || trackName.isEmpty) {
          trackName = _decodeMidiCsvText(payload);
        }
      } else if (metaType == 0x51) {
        if (payload.length != 3) {
          throw FormatException(
            'Tempo meta event must contain 3 bytes in track $trackIndex.',
          );
        }
        final microseconds =
            (payload[0] << 16) | (payload[1] << 8) | payload[2];
        if (microseconds == 0) {
          throw FormatException(
            'Tempo meta event must be greater than zero in track $trackIndex.',
          );
        }
        tempos.add(_MidiCsvTempo(tick, microseconds, tempoOrder++));
      } else if (metaType == 0x2F) {
        if (payload.isNotEmpty) {
          throw FormatException(
            'End of Track meta event must have zero length in track '
            '$trackIndex.',
          );
        }
        break;
      }
      continue;
    }

    if (status == 0xF0 || status == 0xF7) {
      final (length, afterLength) = _readMidiCsvVlq(data, position);
      position = afterLength;
      if (position + length > data.length) {
        throw FormatException('Truncated SysEx event in track $trackIndex.');
      }
      position += length;
      continue;
    }

    throw FormatException(
      'Unsupported MIDI system status 0x${status.toRadixString(16)} in track '
      '$trackIndex.',
    );
  }

  return _ParsedMidiTrack(name: trackName, notes: notes, tempos: tempos);
}

_MidiDivision _parseMidiCsvDivision(int division) {
  if ((division & 0x8000) == 0) {
    if (division == 0) {
      throw const FormatException('MIDI division must be greater than zero.');
    }
    return _MidiDivision(
      isSmpte: false,
      ticksPerQuarter: division,
      framesPerSecond: 0,
      ticksPerFrame: 0,
    );
  }
  final high = (division >> 8) & 0xFF;
  final signedHigh = high >= 128 ? high - 256 : high;
  final frameRate = signedHigh.abs();
  final double framesPerSecond;
  if (frameRate == 24) {
    framesPerSecond = 24;
  } else if (frameRate == 25) {
    framesPerSecond = 25;
  } else if (frameRate == 29) {
    framesPerSecond = 29.97;
  } else if (frameRate == 30) {
    framesPerSecond = 30;
  } else {
    throw FormatException('Unsupported MIDI SMPTE frame rate $signedHigh.');
  }
  final ticksPerFrame = division & 0xFF;
  if (ticksPerFrame == 0) {
    throw const FormatException('MIDI SMPTE ticks per frame must be positive.');
  }
  return _MidiDivision(
    isSmpte: true,
    ticksPerQuarter: 0,
    framesPerSecond: framesPerSecond,
    ticksPerFrame: ticksPerFrame,
  );
}

double _secondsAtMidiTick(
  int tick,
  List<_MidiCsvTempo> tempos,
  _MidiDivision division,
) {
  if (division.isSmpte) {
    return tick / division.ticksPerSecond;
  }
  var seconds = 0.0;
  var lastTick = 0;
  var microsecondsPerQuarter = 500000;
  for (final tempo in tempos) {
    if (tempo.tick >= tick) break;
    if (tempo.tick > lastTick) {
      seconds +=
          (tempo.tick - lastTick) *
          microsecondsPerQuarter /
          1000000 /
          division.ticksPerQuarter;
      lastTick = tempo.tick;
    }
    microsecondsPerQuarter = tempo.microsecondsPerQuarter;
  }
  if (tick > lastTick) {
    seconds +=
        (tick - lastTick) *
        microsecondsPerQuarter /
        1000000 /
        division.ticksPerQuarter;
  }
  return seconds;
}

/// Parses a Standard MIDI File into tempo-aware note CSV records.
MidiCsvResult parseMidiCsv(List<int> bytes) {
  if (bytes.length > _midiCsvMaxBytes) {
    throw ArgumentError('MIDI file must be at most 2 MB.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('MIDI bytes must be between 0 and 255.');
    }
  }
  if (bytes.length < 14 ||
      String.fromCharCodes(bytes.sublist(0, 4)) != 'MThd') {
    throw const FormatException('Not a valid Standard MIDI File.');
  }
  final headerLength = _readMidiCsvUint32(bytes, 4);
  if (headerLength < 6 || 8 + headerLength > bytes.length) {
    throw const FormatException('Invalid MIDI header length.');
  }
  final format = _readMidiCsvUint16(bytes, 8);
  final declaredTracks = _readMidiCsvUint16(bytes, 10);
  final divisionValue = _readMidiCsvUint16(bytes, 12);
  if (format > 2) {
    throw FormatException('Unsupported MIDI format $format.');
  }
  if (declaredTracks == 0) {
    throw const FormatException('MIDI file declares zero tracks.');
  }
  final division = _parseMidiCsvDivision(divisionValue);
  final tracks = <_ParsedMidiTrack>[];
  var offset = 8 + headerLength;
  var tempoOrder = 0;
  while (offset + 8 <= bytes.length) {
    final chunkType = String.fromCharCodes(bytes.sublist(offset, offset + 4));
    final chunkLength = _readMidiCsvUint32(bytes, offset + 4);
    final chunkStart = offset + 8;
    if (chunkStart + chunkLength > bytes.length) {
      throw FormatException('Truncated MIDI chunk "$chunkType".');
    }
    if (chunkType == 'MTrk') {
      final parsed = _parseMidiCsvTrack(
        bytes.sublist(chunkStart, chunkStart + chunkLength),
        trackIndex: tracks.length,
        orderStart: tempoOrder,
      );
      tempoOrder += parsed.tempos.length;
      tracks.add(parsed);
    }
    offset = chunkStart + chunkLength;
  }
  if (tracks.isEmpty) {
    throw const FormatException('MIDI file contains no track chunks.');
  }
  final globalTempos = <_MidiCsvTempo>[];
  if (format != 2) {
    for (final track in tracks) {
      globalTempos.addAll(track.tempos);
    }
    globalTempos.sort((first, second) {
      final byTick = first.tick.compareTo(second.tick);
      return byTick != 0 ? byTick : first.order.compareTo(second.order);
    });
  }
  final notes = <MidiCsvNote>[];
  for (var trackIndex = 0; trackIndex < tracks.length; trackIndex++) {
    final track = tracks[trackIndex];
    final tempos = format == 2
        ? (List<_MidiCsvTempo>.from(track.tempos)..sort((first, second) {
            final byTick = first.tick.compareTo(second.tick);
            return byTick != 0 ? byTick : first.order.compareTo(second.order);
          }))
        : globalTempos;
    for (final raw in track.notes) {
      final startSeconds = _secondsAtMidiTick(raw.startTick, tempos, division);
      final endSeconds = _secondsAtMidiTick(raw.endTick, tempos, division);
      notes.add(
        MidiCsvNote(
          track: raw.track,
          trackName: track.name,
          channel: raw.channel,
          note: raw.note,
          velocity: raw.velocity,
          startTick: raw.startTick,
          endTick: raw.endTick,
          startSeconds: startSeconds,
          endSeconds: endSeconds,
          program: raw.program,
        ),
      );
    }
  }
  notes.sort((first, second) {
    final byStart = first.startTick.compareTo(second.startTick);
    if (byStart != 0) return byStart;
    final byTrack = first.track.compareTo(second.track);
    if (byTrack != 0) return byTrack;
    final byChannel = first.channel.compareTo(second.channel);
    if (byChannel != 0) return byChannel;
    final byNote = first.note.compareTo(second.note);
    if (byNote != 0) return byNote;
    return first.endTick.compareTo(second.endTick);
  });
  return MidiCsvResult(
    format: format,
    trackCount: tracks.length,
    notes: notes,
    csv: midiNotesToCsv(notes),
    isSmpte: division.isSmpte,
    ticksPerQuarter: division.isSmpte ? null : division.ticksPerQuarter,
    smpteFramesPerSecond: division.isSmpte ? division.framesPerSecond : null,
    smpteTicksPerFrame: division.isSmpte ? division.ticksPerFrame : null,
  );
}

/// Converts MIDI file bytes directly to CSV text.
String midiToCsv(List<int> bytes, {bool includeHeader = true}) {
  final result = parseMidiCsv(bytes);
  if (includeHeader) return result.csv;
  return midiNotesToCsv(result.notes, includeHeader: false);
}
