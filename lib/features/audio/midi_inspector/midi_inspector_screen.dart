import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../../../core/widgets/shared_widgets.dart';

class MidiTempoEvent {
  const MidiTempoEvent({
    required this.tick,
    required this.microsecondsPerQuarter,
    required this.trackIndex,
  });

  final int tick;
  final int microsecondsPerQuarter;
  final int trackIndex;

  double get bpm => 60000000 / microsecondsPerQuarter;
  String get bpmLabel => '${bpm.toStringAsFixed(2)} BPM';
}

class MidiTimeSignature {
  const MidiTimeSignature({
    required this.numerator,
    required this.denominator,
    required this.clocksPerClick,
    required this.thirtySecondsPerQuarter,
  });

  final int numerator;
  final int denominator;
  final int clocksPerClick;
  final int thirtySecondsPerQuarter;

  String get label => '$numerator/$denominator';
}

class MidiTrackInfo {
  const MidiTrackInfo({
    required this.index,
    required this.name,
    required this.eventCount,
    required this.noteOnCount,
    required this.noteOffCount,
    required this.controlChangeCount,
    required this.pitchBendCount,
    required this.channelPressureCount,
    required this.sysexCount,
    required this.channels,
    required this.programs,
    required this.endTick,
    required this.hasEndOfTrack,
  });

  final int index;
  final String? name;
  final int eventCount;
  final int noteOnCount;
  final int noteOffCount;
  final int controlChangeCount;
  final int pitchBendCount;
  final int channelPressureCount;
  final int sysexCount;
  final List<int> channels;
  final List<int> programs;
  final int endTick;
  final bool hasEndOfTrack;

  String get nameLabel =>
      name == null || name!.isEmpty ? 'Track $index' : name!;
  String get channelLabel => channels.isEmpty ? 'None' : channels.join(', ');
  String get programLabel => programs.isEmpty ? 'None' : programs.join(', ');
}

class MidiFileInfo {
  const MidiFileInfo({
    required this.format,
    required this.declaredTrackCount,
    required this.isSmpte,
    required this.ticksPerQuarterNote,
    required this.smpteFramesPerSecond,
    required this.smpteTicksPerFrame,
    required this.tracks,
    required this.tempoEvents,
    required this.timeSignatures,
    required this.keySignatures,
    required this.warnings,
  });

  final int format;
  final int declaredTrackCount;
  final bool isSmpte;
  final int? ticksPerQuarterNote;
  final int? smpteFramesPerSecond;
  final int? smpteTicksPerFrame;
  final List<MidiTrackInfo> tracks;
  final List<MidiTempoEvent> tempoEvents;
  final List<MidiTimeSignature> timeSignatures;
  final List<String> keySignatures;
  final List<String> warnings;

  int get trackCount => tracks.length;

  String get formatLabel => switch (format) {
    0 => '0 (single track)',
    1 => '1 (multi-track)',
    2 => '2 (independent tracks)',
    _ => '$format',
  };

  String get divisionLabel {
    if (isSmpte) {
      return 'SMPTE -$smpteFramesPerSecond fps, '
          '$smpteTicksPerFrame ticks/frame';
    }
    return '$ticksPerQuarterNote PPQ';
  }

  MidiTempoEvent? get initialTempo =>
      tempoEvents.isEmpty ? null : tempoEvents.first;

  String get tempoLabel {
    final tempo = initialTempo;
    if (tempo == null) return '120.00 BPM (default)';
    return '${tempo.bpmLabel} (${tempo.microsecondsPerQuarter} µs/quarter)';
  }

  MidiTimeSignature? get initialTimeSignature =>
      timeSignatures.isEmpty ? null : timeSignatures.first;

  String get timeSignatureLabel =>
      initialTimeSignature?.label ?? '4/4 (default)';

  String? get keySignature =>
      keySignatures.isEmpty ? null : keySignatures.first;

  String get keySignatureLabel => keySignature ?? 'Not specified';

  int get totalTicks {
    var maximum = 0;
    for (final track in tracks) {
      if (track.endTick > maximum) maximum = track.endTick;
    }
    return maximum;
  }

  int get totalNotes => tracks.fold(0, (sum, track) => sum + track.noteOnCount);

  List<int> get usedChannels {
    final values = <int>{};
    for (final track in tracks) {
      values.addAll(track.channels);
    }
    return values.toList()..sort();
  }

  List<int> get usedPrograms {
    final values = <int>{};
    for (final track in tracks) {
      values.addAll(track.programs);
    }
    return values.toList()..sort();
  }

  String get channelLabel =>
      usedChannels.isEmpty ? 'None' : usedChannels.join(', ');
  String get programLabel =>
      usedPrograms.isEmpty ? 'None' : usedPrograms.join(', ');

  String get trackNamesLabel {
    final names = <String>[];
    for (final track in tracks) {
      final name = track.name;
      if (name != null && name.isNotEmpty && !names.contains(name)) {
        names.add(name);
      }
    }
    return names.isEmpty ? 'None' : names.join(', ');
  }
}

const List<String> _midiMajorKeys = [
  'Cb',
  'Gb',
  'Db',
  'Ab',
  'Eb',
  'Bb',
  'F',
  'C',
  'G',
  'D',
  'A',
  'E',
  'B',
  'F#',
  'C#',
];

const List<String> _midiMinorKeys = [
  'Ab',
  'Eb',
  'Bb',
  'F',
  'C',
  'G',
  'D',
  'A',
  'E',
  'B',
  'F#',
  'C#',
  'G#',
  'D#',
  'A#',
];

String _midiKeySignatureLabel(int sharpsFlats, int mode) {
  if (mode == 0) return '${_midiMajorKeys[sharpsFlats + 7]} major';
  return '${_midiMinorKeys[sharpsFlats + 7]} minor';
}

String _decodeMidiText(List<int> bytes) {
  try {
    final decoded = utf8.decode(bytes);
    if (!decoded.contains('\uFFFD')) return decoded;
  } on FormatException {
    // Fall back to Latin-1 for legacy MIDI text.
  }
  return latin1.decode(bytes);
}

(int, int) _readMidiVlq(List<int> data, int offset) {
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

int _readMidiUint16(List<int> bytes, int offset) =>
    (bytes[offset] << 8) | bytes[offset + 1];

int _readMidiUint32(List<int> bytes, int offset) =>
    (bytes[offset] << 24) |
    (bytes[offset + 1] << 16) |
    (bytes[offset + 2] << 8) |
    bytes[offset + 3];

class _MidiTrackParseResult {
  const _MidiTrackParseResult({
    required this.track,
    required this.tempoEvents,
    required this.timeSignatures,
    required this.keySignatures,
  });

  final MidiTrackInfo track;
  final List<MidiTempoEvent> tempoEvents;
  final List<MidiTimeSignature> timeSignatures;
  final List<String> keySignatures;
}

_MidiTrackParseResult _parseMidiTrack(List<int> data, {required int index}) {
  var position = 0;
  var tick = 0;
  var runningStatus = 0;
  var eventCount = 0;
  var noteOnCount = 0;
  var noteOffCount = 0;
  var controlChangeCount = 0;
  var pitchBendCount = 0;
  var channelPressureCount = 0;
  var sysexCount = 0;
  String? trackName;
  var hasEndOfTrack = false;
  final channels = <int>{};
  final programs = <int>{};
  final tempoEvents = <MidiTempoEvent>[];
  final timeSignatures = <MidiTimeSignature>[];
  final keySignatures = <String>[];

  while (position < data.length) {
    final (delta, afterDelta) = _readMidiVlq(data, position);
    position = afterDelta;
    tick += delta;
    if (position >= data.length) {
      throw FormatException('Truncated MIDI event in track $index.');
    }
    final first = data[position++];
    final int status;
    int? firstData;
    if (first >= 0x80) {
      status = first;
    } else {
      if (runningStatus == 0) {
        throw FormatException(
          'Running status used before a status byte in track $index.',
        );
      }
      status = runningStatus;
      firstData = first;
    }

    if (status < 0xF0) {
      runningStatus = status;
      eventCount++;
      final type = status & 0xF0;
      final channel = (status & 0x0F) + 1;
      channels.add(channel);

      int readDataByte() {
        final int byte;
        final pending = firstData;
        if (pending != null) {
          byte = pending;
          firstData = null;
        } else {
          if (position >= data.length) {
            throw FormatException(
              'Truncated MIDI channel message in track $index.',
            );
          }
          byte = data[position++];
        }
        if (byte > 0x7F) {
          throw FormatException(
            'Invalid MIDI data byte 0x${byte.toRadixString(16).padLeft(2, '0')} '
            'in track $index.',
          );
        }
        return byte;
      }

      switch (type) {
        case 0x80:
          readDataByte();
          readDataByte();
          noteOffCount++;
        case 0x90:
          readDataByte();
          final velocity = readDataByte();
          if (velocity > 0) {
            noteOnCount++;
          } else {
            noteOffCount++;
          }
        case 0xA0:
          readDataByte();
          readDataByte();
        case 0xB0:
          readDataByte();
          readDataByte();
          controlChangeCount++;
        case 0xC0:
          programs.add(readDataByte());
        case 0xD0:
          readDataByte();
          channelPressureCount++;
        case 0xE0:
          readDataByte();
          readDataByte();
          pitchBendCount++;
        default:
          throw FormatException(
            'Unsupported MIDI channel message in track $index.',
          );
      }
      continue;
    }

    if (status == 0xFF) {
      if (position >= data.length) {
        throw FormatException('Truncated meta event in track $index.');
      }
      final metaType = data[position++];
      final (length, afterLength) = _readMidiVlq(data, position);
      position = afterLength;
      if (position + length > data.length) {
        throw FormatException('Truncated meta event data in track $index.');
      }
      final payload = data.sublist(position, position + length);
      position += length;
      eventCount++;
      switch (metaType) {
        case 0x03:
          if (trackName == null || trackName.isEmpty) {
            trackName = _decodeMidiText(payload);
          }
        case 0x51:
          if (payload.length != 3) {
            throw FormatException(
              'Tempo meta event must contain 3 bytes in track $index.',
            );
          }
          final microseconds =
              (payload[0] << 16) | (payload[1] << 8) | payload[2];
          if (microseconds == 0) {
            throw FormatException(
              'Tempo meta event must be greater than zero in track $index.',
            );
          }
          tempoEvents.add(
            MidiTempoEvent(
              tick: tick,
              microsecondsPerQuarter: microseconds,
              trackIndex: index,
            ),
          );
        case 0x58:
          if (payload.length < 4) {
            throw FormatException(
              'Time signature meta event must contain 4 bytes in track $index.',
            );
          }
          if (payload[0] == 0) {
            throw FormatException(
              'Time signature numerator must be greater than zero in track '
              '$index.',
            );
          }
          if (payload[1] > 6) {
            throw FormatException(
              'Unsupported time signature denominator power in track $index.',
            );
          }
          timeSignatures.add(
            MidiTimeSignature(
              numerator: payload[0],
              denominator: 1 << payload[1],
              clocksPerClick: payload[2],
              thirtySecondsPerQuarter: payload[3],
            ),
          );
        case 0x59:
          if (payload.length < 2) {
            throw FormatException(
              'Key signature meta event must contain 2 bytes in track $index.',
            );
          }
          final sharpsFlats = payload[0] >= 128 ? payload[0] - 256 : payload[0];
          if (sharpsFlats < -7 || sharpsFlats > 7) {
            throw FormatException(
              'Key signature accidental count must be between -7 and 7 in '
              'track $index.',
            );
          }
          if (payload[1] != 0 && payload[1] != 1) {
            throw FormatException(
              'Key signature mode must be 0 or 1 in track $index.',
            );
          }
          keySignatures.add(_midiKeySignatureLabel(sharpsFlats, payload[1]));
        case 0x2F:
          if (payload.isNotEmpty) {
            throw FormatException(
              'End of Track meta event must have zero length in track $index.',
            );
          }
          hasEndOfTrack = true;
      }
      if (hasEndOfTrack) break;
    } else if (status == 0xF0 || status == 0xF7) {
      final (length, afterLength) = _readMidiVlq(data, position);
      position = afterLength;
      if (position + length > data.length) {
        throw FormatException('Truncated SysEx event in track $index.');
      }
      position += length;
      sysexCount++;
      eventCount++;
    } else {
      throw FormatException(
        'Unsupported MIDI system status 0x${status.toRadixString(16)} in track '
        '$index.',
      );
    }
  }

  return _MidiTrackParseResult(
    track: MidiTrackInfo(
      index: index,
      name: trackName,
      eventCount: eventCount,
      noteOnCount: noteOnCount,
      noteOffCount: noteOffCount,
      controlChangeCount: controlChangeCount,
      pitchBendCount: pitchBendCount,
      channelPressureCount: channelPressureCount,
      sysexCount: sysexCount,
      channels: channels.toList()..sort(),
      programs: programs.toList()..sort(),
      endTick: tick,
      hasEndOfTrack: hasEndOfTrack,
    ),
    tempoEvents: tempoEvents,
    timeSignatures: timeSignatures,
    keySignatures: keySignatures,
  );
}

/// Inspects a Standard MIDI File byte sequence.
MidiFileInfo inspectMidiFile(List<int> bytes) {
  if (bytes.length > 2 * 1024 * 1024) {
    throw ArgumentError('MIDI file must be at most 2 MB.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('MIDI bytes must be between 0 and 255.');
    }
  }
  if (bytes.isEmpty) {
    throw const FormatException('MIDI file is empty.');
  }
  if (bytes.length < 14 ||
      bytes[0] != 0x4D ||
      bytes[1] != 0x54 ||
      bytes[2] != 0x68 ||
      bytes[3] != 0x64) {
    throw const FormatException(
      'Not a Standard MIDI File (missing MThd header).',
    );
  }
  final headerLength = _readMidiUint32(bytes, 4);
  if (headerLength < 6) {
    throw const FormatException('MIDI header chunk is too short.');
  }
  if (8 + headerLength > bytes.length) {
    throw const FormatException('Truncated MIDI header chunk.');
  }
  final format = _readMidiUint16(bytes, 8);
  if (format > 2) {
    throw FormatException('Unsupported MIDI format $format.');
  }
  final declaredTrackCount = _readMidiUint16(bytes, 10);
  if (declaredTrackCount == 0) {
    throw const FormatException('MIDI header declares zero tracks.');
  }
  final division = _readMidiUint16(bytes, 12);
  final warnings = <String>[];
  if (format == 0 && declaredTrackCount != 1) {
    warnings.add('Format 0 MIDI files should declare exactly one track.');
  }
  final isSmpte = (division & 0x8000) != 0;
  int? ticksPerQuarterNote;
  int? smpteFramesPerSecond;
  int? smpteTicksPerFrame;
  if (isSmpte) {
    smpteFramesPerSecond = 256 - ((division >> 8) & 0xFF);
    smpteTicksPerFrame = division & 0xFF;
    if (smpteFramesPerSecond <= 0 || smpteTicksPerFrame <= 0) {
      throw const FormatException('Invalid SMPTE MIDI division.');
    }
  } else {
    ticksPerQuarterNote = division;
    if (ticksPerQuarterNote <= 0) {
      throw const FormatException(
        'MIDI PPQ division must be greater than zero.',
      );
    }
  }

  var offset = 8 + headerLength;
  final tracks = <MidiTrackInfo>[];
  final tempoEvents = <MidiTempoEvent>[];
  final timeSignatures = <MidiTimeSignature>[];
  final keySignatures = <String>[];
  var trackIndex = 0;
  while (offset < bytes.length) {
    if (bytes.length - offset < 8) {
      throw const FormatException('Truncated MIDI chunk header.');
    }
    final chunkId = String.fromCharCodes(bytes.sublist(offset, offset + 4));
    final chunkLength = _readMidiUint32(bytes, offset + 4);
    final dataStart = offset + 8;
    if (dataStart + chunkLength > bytes.length) {
      throw FormatException('Truncated MIDI chunk "$chunkId".');
    }
    if (chunkId == 'MTrk') {
      trackIndex++;
      final result = _parseMidiTrack(
        bytes.sublist(dataStart, dataStart + chunkLength),
        index: trackIndex,
      );
      tracks.add(result.track);
      tempoEvents.addAll(result.tempoEvents);
      timeSignatures.addAll(result.timeSignatures);
      keySignatures.addAll(result.keySignatures);
      if (!result.track.hasEndOfTrack) {
        warnings.add(
          'Track $trackIndex is missing an End of Track meta event.',
        );
      }
    } else {
      warnings.add('Skipped unknown MIDI chunk "$chunkId".');
    }
    offset = dataStart + chunkLength;
  }
  if (tracks.isEmpty) {
    throw const FormatException('MIDI file contains no track chunks.');
  }
  if (tracks.length != declaredTrackCount) {
    warnings.add(
      'Header declares $declaredTrackCount tracks but found ${tracks.length}.',
    );
  }
  return MidiFileInfo(
    format: format,
    declaredTrackCount: declaredTrackCount,
    isSmpte: isSmpte,
    ticksPerQuarterNote: ticksPerQuarterNote,
    smpteFramesPerSecond: smpteFramesPerSecond,
    smpteTicksPerFrame: smpteTicksPerFrame,
    tracks: tracks,
    tempoEvents: tempoEvents,
    timeSignatures: timeSignatures,
    keySignatures: keySignatures,
    warnings: warnings,
  );
}

/// Parses MIDI file bytes from whitespace-separated or contiguous hex input.
List<int> parseMidiHex(String input) {
  var cleaned = input.trim().replaceAll(RegExp(r'\s+'), '');
  if (cleaned.isEmpty) {
    throw const FormatException('Enter MIDI file bytes in hex.');
  }
  cleaned = cleaned.replaceAll(RegExp(r'0[xX]'), '');
  if (cleaned.isEmpty) {
    throw const FormatException('Enter MIDI file bytes in hex.');
  }
  if (cleaned.length.isOdd) {
    throw const FormatException(
      'MIDI hex input must contain an even number of digits.',
    );
  }
  if (!RegExp(r'^[0-9a-fA-F]+$').hasMatch(cleaned)) {
    throw const FormatException('MIDI hex input contains invalid characters.');
  }
  if (cleaned.length > 4000000) {
    throw ArgumentError('MIDI file must be at most 2 MB.');
  }
  final bytes = List<int>.filled(cleaned.length ~/ 2, 0);
  for (var index = 0; index < bytes.length; index++) {
    bytes[index] = int.parse(
      cleaned.substring(index * 2, index * 2 + 2),
      radix: 16,
    );
  }
  return bytes;
}

String _midiBytesToHex(List<int> bytes) {
  final buffer = StringBuffer();
  for (var index = 0; index < bytes.length; index++) {
    if (index > 0 && index % 16 == 0) buffer.write('\n');
    if (index > 0 && index % 16 != 0) buffer.write(' ');
    buffer.write(bytes[index].toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}

/// Formats the full MIDI inspection result as a readable report.
String formatMidiFileReport(MidiFileInfo info) {
  final lines = <String>[
    'MIDI File Summary',
    'Format: ${info.formatLabel}',
    'Tracks: ${info.trackCount} (declared ${info.declaredTrackCount})',
    'Division: ${info.divisionLabel}',
    'Initial tempo: ${info.tempoLabel}',
    'Time signature: ${info.timeSignatureLabel}',
    'Key signature: ${info.keySignatureLabel}',
    'Total ticks: ${info.totalTicks}',
    'Note on events: ${info.totalNotes}',
    'Channels: ${info.channelLabel}',
    'Programs: ${info.programLabel}',
    'Track names: ${info.trackNamesLabel}',
    if (info.tempoEvents.length > 1)
      'Tempo changes: ${info.tempoEvents.length}',
    if (info.warnings.isNotEmpty) 'Warnings: ${info.warnings.join('; ')}',
  ];
  for (final track in info.tracks) {
    lines.add('');
    lines.add('Track ${track.index}: ${track.nameLabel}');
    lines.add('  Events: ${track.eventCount}');
    lines.add('  Notes on/off: ${track.noteOnCount}/${track.noteOffCount}');
    lines.add('  Channels: ${track.channelLabel}');
    lines.add('  Programs: ${track.programLabel}');
    lines.add('  Control changes: ${track.controlChangeCount}');
    if (track.pitchBendCount > 0) {
      lines.add('  Pitch bends: ${track.pitchBendCount}');
    }
    if (track.channelPressureCount > 0) {
      lines.add('  Channel pressure: ${track.channelPressureCount}');
    }
    if (track.sysexCount > 0) {
      lines.add('  SysEx events: ${track.sysexCount}');
    }
    lines.add('  End tick: ${track.endTick}');
  }
  return lines.join('\n');
}

const String _defaultMidiHex =
    '4d 54 68 64 00 00 00 06 00 01 00 02 01 e0 '
    '4d 54 72 6b 00 00 00 28 00 ff 03 0b 54 65 6d 70 6f 20 '
    '54 72 61 63 6b 00 ff 51 03 07 a1 20 00 ff 58 04 04 02 '
    '18 08 00 ff 59 02 00 00 00 ff 2f 00 4d 54 72 6b 00 00 '
    '00 22 00 ff 03 05 50 69 61 6e 6f 00 c0 00 00 90 3c 64 '
    '83 60 80 3c 00 00 90 40 50 83 60 80 40 00 00 ff 2f 00';

class MidiFileInspectorScreen extends StatefulWidget {
  const MidiFileInspectorScreen({super.key});

  @override
  State<MidiFileInspectorScreen> createState() =>
      _MidiFileInspectorScreenState();
}

class _MidiFileInspectorScreenState extends State<MidiFileInspectorScreen> {
  final _controller = TextEditingController(text: _defaultMidiHex);
  String? _loadedName;
  String _fileError = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final file = await FileService.pickMidi();
    if (file == null) return;
    try {
      final bytes = await file.readAsBytes();
      if (bytes.length > 2 * 1024 * 1024) {
        throw ArgumentError('MIDI file must be at most 2 MB.');
      }
      if (!mounted) return;
      setState(() {
        _loadedName = file.path.split(RegExp(r'[\\/]')).last;
        _controller.text = _midiBytesToHex(bytes);
        _fileError = '';
      });
    } on ArgumentError catch (caught) {
      if (!mounted) return;
      setState(() => _fileError = '${caught.message}');
    } on FileSystemException catch (caught) {
      if (!mounted) return;
      setState(
        () => _fileError = 'Could not read MIDI file: ${caught.message}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    MidiFileInfo? info;
    var error = _fileError;
    if (_controller.text.trim().isNotEmpty) {
      try {
        info = inspectMidiFile(parseMidiHex(_controller.text));
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    final result = info;
    final report = result == null ? '' : formatMidiFileReport(result);
    return Scaffold(
      appBar: AppBar(
        title: const Text('MIDI File Inspector'),
        actions: [
          if (result != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: CopyButton(text: report, label: 'Report'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect Standard MIDI Files from hex data or a .mid file: format, '
            'tracks, division, tempo, time signature, notes, channels, and '
            'programs.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: _pickFile,
                icon: const Icon(Icons.audio_file_outlined),
                label: Text(
                  _loadedName == null ? 'Pick MIDI file' : 'Change MIDI file',
                ),
              ),
              if (_loadedName != null)
                Text(_loadedName!, style: theme.textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 6,
            maxLines: 12,
            onChanged: (_) => setState(() {
              _loadedName = null;
              _fileError = '';
            }),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'MIDI file bytes (hex)',
              helperText:
                  'Whitespace-separated or contiguous hex; optional 0x prefix.',
              alignLabelWithHint: true,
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
                          'MIDI file summary',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (result != null) ...[
                    _detailRow(theme, 'Format', result.formatLabel),
                    _detailRow(
                      theme,
                      'Tracks',
                      '${result.trackCount} (declared '
                          '${result.declaredTrackCount})',
                    ),
                    _detailRow(theme, 'Division', result.divisionLabel),
                    _detailRow(theme, 'Initial tempo', result.tempoLabel),
                    _detailRow(
                      theme,
                      'Time signature',
                      result.timeSignatureLabel,
                    ),
                    _detailRow(
                      theme,
                      'Key signature',
                      result.keySignatureLabel,
                    ),
                    _detailRow(theme, 'Total ticks', '${result.totalTicks}'),
                    _detailRow(theme, 'Note on events', '${result.totalNotes}'),
                    _detailRow(theme, 'Channels', result.channelLabel),
                    _detailRow(theme, 'Programs', result.programLabel),
                    _detailRow(theme, 'Track names', result.trackNamesLabel),
                    if (result.warnings.isNotEmpty)
                      _detailRow(
                        theme,
                        'Warnings',
                        result.warnings.join('\n'),
                        highlightError: true,
                      ),
                  ] else
                    Text(
                      'Enter MIDI file bytes in hex to inspect.',
                      style: theme.textTheme.bodyMedium,
                    ),
                ],
              ),
            ),
          ),
          if (result != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Tracks',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final track in result.tracks) ...[
                      Text(
                        'Track ${track.index}: ${track.nameLabel}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Events ${track.eventCount} · Notes '
                        '${track.noteOnCount}/${track.noteOffCount} · '
                        'Channels ${track.channelLabel} · Programs '
                        '${track.programLabel} · End tick ${track.endTick}',
                        style: theme.textTheme.bodySmall,
                      ),
                      if (track != result.tracks.last)
                        const Divider(height: 16),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _detailRow(
    ThemeData theme,
    String label,
    String value, {
    bool highlightError = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 135,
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
                color: highlightError ? theme.colorScheme.error : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
