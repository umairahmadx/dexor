import 'dart:math' as math;
import 'dart:typed_data';

enum Mp3Version { mpeg1, mpeg2, mpeg25 }

extension Mp3VersionX on Mp3Version {
  String get label => switch (this) {
    Mp3Version.mpeg1 => 'MPEG-1',
    Mp3Version.mpeg2 => 'MPEG-2',
    Mp3Version.mpeg25 => 'MPEG-2.5',
  };
}

class Mp3Frame {
  const Mp3Frame({
    required this.offset,
    required this.length,
    required this.bitrateKbps,
    required this.sampleRate,
    required this.channels,
    required this.version,
    required this.samplesPerFrame,
  });

  final int offset;
  final int length;
  final int bitrateKbps;
  final int sampleRate;
  final int channels;
  final Mp3Version version;
  final int samplesPerFrame;

  double get durationSeconds => samplesPerFrame / sampleRate;
}

class ParsedMp3 {
  ParsedMp3({
    required this.bytes,
    required this.audioStart,
    required this.audioEnd,
    required this.id3v2Size,
    required this.id3v2Bytes,
    required this.hasId3v1,
    required this.hasVbrHeader,
    required this.frames,
  });

  final Uint8List bytes;
  final int audioStart;
  final int audioEnd;
  final int id3v2Size;
  final Uint8List id3v2Bytes;
  final bool hasId3v1;
  final bool hasVbrHeader;
  final List<Mp3Frame> frames;

  double get durationSeconds =>
      frames.fold<double>(0, (sum, frame) => sum + frame.durationSeconds);
}

class Mp3AudioInfo {
  const Mp3AudioInfo({
    required this.fileSizeBytes,
    required this.frameCount,
    required this.durationSeconds,
    required this.averageBitrateKbps,
    required this.constantBitrateKbps,
    required this.sampleRate,
    required this.channels,
    required this.version,
    required this.hasId3v2,
    required this.id3v2Size,
    required this.hasId3v1,
    required this.hasVbrHeader,
  });

  final int fileSizeBytes;
  final int frameCount;
  final double durationSeconds;
  final double averageBitrateKbps;
  final int? constantBitrateKbps;
  final int sampleRate;
  final int channels;
  final Mp3Version version;
  final bool hasId3v2;
  final int id3v2Size;
  final bool hasId3v1;
  final bool hasVbrHeader;

  bool get isVbr => constantBitrateKbps == null;

  String get durationLabel => formatMp3Duration(durationSeconds);

  String get bitrateLabel => isVbr
      ? 'VBR (~${averageBitrateKbps.toStringAsFixed(1)} kbps)'
      : '$constantBitrateKbps kbps';
}

const _mpeg1Layer3Bitrates = <int>[
  0,
  32,
  40,
  48,
  56,
  64,
  80,
  96,
  112,
  128,
  160,
  192,
  224,
  256,
  320,
  0,
];
const _mpeg2Layer3Bitrates = <int>[
  0,
  8,
  16,
  24,
  32,
  40,
  48,
  56,
  64,
  80,
  96,
  112,
  128,
  144,
  160,
  0,
];
const _mpeg1SampleRates = <int>[44100, 48000, 32000, 0];
const _mpeg2SampleRates = <int>[22050, 24000, 16000, 0];
const _mpeg25SampleRates = <int>[11025, 12000, 8000, 0];

class _FrameHeader {
  const _FrameHeader({
    required this.frameLength,
    required this.bitrateKbps,
    required this.sampleRate,
    required this.channels,
    required this.version,
    required this.samplesPerFrame,
  });

  final int frameLength;
  final int bitrateKbps;
  final int sampleRate;
  final int channels;
  final Mp3Version version;
  final int samplesPerFrame;
}

_FrameHeader? _readHeader(Uint8List bytes, int offset, int limit) {
  if (offset + 4 > limit) return null;
  final b0 = bytes[offset];
  final b1 = bytes[offset + 1];
  final b2 = bytes[offset + 2];
  final b3 = bytes[offset + 3];
  if (b0 != 0xFF || (b1 & 0xE0) != 0xE0) return null;
  final versionBits = (b1 >> 3) & 0x03;
  final layerBits = (b1 >> 1) & 0x03;
  if (versionBits == 1 || layerBits == 0) return null;
  if (layerBits != 1) {
    throw const FormatException(
      'Unsupported MPEG audio layer. Only MP3 Layer III is supported.',
    );
  }
  final version = switch (versionBits) {
    3 => Mp3Version.mpeg1,
    2 => Mp3Version.mpeg2,
    0 => Mp3Version.mpeg25,
    _ => Mp3Version.mpeg1,
  };
  final bitrateIndex = (b2 >> 4) & 0x0F;
  if (bitrateIndex == 0 || bitrateIndex == 15) return null;
  final sampleRateIndex = (b2 >> 2) & 0x03;
  if (sampleRateIndex == 3) return null;
  final bitrateTable = version == Mp3Version.mpeg1
      ? _mpeg1Layer3Bitrates
      : _mpeg2Layer3Bitrates;
  final sampleRateTable = switch (version) {
    Mp3Version.mpeg1 => _mpeg1SampleRates,
    Mp3Version.mpeg2 => _mpeg2SampleRates,
    Mp3Version.mpeg25 => _mpeg25SampleRates,
  };
  final bitrateKbps = bitrateTable[bitrateIndex];
  final sampleRate = sampleRateTable[sampleRateIndex];
  final padding = (b2 >> 1) & 1;
  final samplesPerFrame = version == Mp3Version.mpeg1 ? 1152 : 576;
  final frameLength =
      (version == Mp3Version.mpeg1 ? 144 : 72) *
          bitrateKbps *
          1000 ~/
          sampleRate +
      padding;
  if (frameLength < 4 || offset + frameLength > limit) return null;
  final channelMode = (b3 >> 6) & 0x03;
  return _FrameHeader(
    frameLength: frameLength,
    bitrateKbps: bitrateKbps,
    sampleRate: sampleRate,
    channels: channelMode == 3 ? 1 : 2,
    version: version,
    samplesPerFrame: samplesPerFrame,
  );
}

bool _hasVbrHeader(Uint8List bytes, int offset, int frameLength) {
  final end = math.min(offset + frameLength, offset + 200);
  for (var index = offset + 4; index + 4 <= end; index++) {
    final c0 = bytes[index];
    final c1 = bytes[index + 1];
    final c2 = bytes[index + 2];
    final c3 = bytes[index + 3];
    final isXing = c0 == 0x58 && c1 == 0x69 && c2 == 0x6E && c3 == 0x67;
    final isInfo = c0 == 0x49 && c1 == 0x6E && c2 == 0x66 && c3 == 0x6F;
    final isVbri = c0 == 0x56 && c1 == 0x42 && c2 == 0x52 && c3 == 0x49;
    if (isXing || isInfo || isVbri) return true;
  }
  return false;
}

/// Parses MP3 Layer III frames, skipping ID3v2/ID3v1 tags and VBR info frames.
ParsedMp3 parseMp3(Uint8List bytes) {
  if (bytes.isEmpty) {
    throw const FormatException('MP3 file is empty.');
  }
  var audioStart = 0;
  var id3v2Size = 0;
  while (audioStart + 10 <= bytes.length &&
      bytes[audioStart] == 0x49 &&
      bytes[audioStart + 1] == 0x44 &&
      bytes[audioStart + 2] == 0x33) {
    final majorVersion = bytes[audioStart + 3];
    if (majorVersion == 0xFF) {
      throw const FormatException('Invalid ID3v2 tag version.');
    }
    final flags = bytes[audioStart + 5];
    final size =
        ((bytes[audioStart + 6] & 0x7F) << 21) |
        ((bytes[audioStart + 7] & 0x7F) << 14) |
        ((bytes[audioStart + 8] & 0x7F) << 7) |
        (bytes[audioStart + 9] & 0x7F);
    final footerSize = (flags & 0x10) != 0 ? 10 : 0;
    final total = 10 + size + footerSize;
    if (audioStart + total > bytes.length) {
      throw const FormatException('Invalid ID3v2 tag size.');
    }
    id3v2Size += total;
    audioStart += total;
  }
  var audioEnd = bytes.length;
  var hasId3v1 = false;
  if (audioEnd - audioStart >= 128 &&
      bytes[audioEnd - 128] == 0x54 &&
      bytes[audioEnd - 127] == 0x41 &&
      bytes[audioEnd - 126] == 0x47) {
    audioEnd -= 128;
    hasId3v1 = true;
  }
  final frames = <Mp3Frame>[];
  var offset = audioStart;
  var hasVbrHeader = false;
  while (offset + 4 <= audioEnd) {
    final header = _readHeader(bytes, offset, audioEnd);
    if (header == null) {
      if (frames.isNotEmpty) break;
      offset++;
      continue;
    }
    if (frames.isEmpty &&
        !hasVbrHeader &&
        _hasVbrHeader(bytes, offset, header.frameLength)) {
      hasVbrHeader = true;
      offset += header.frameLength;
      continue;
    }
    frames.add(
      Mp3Frame(
        offset: offset,
        length: header.frameLength,
        bitrateKbps: header.bitrateKbps,
        sampleRate: header.sampleRate,
        channels: header.channels,
        version: header.version,
        samplesPerFrame: header.samplesPerFrame,
      ),
    );
    offset += header.frameLength;
  }
  if (frames.isEmpty) {
    throw const FormatException(
      'No valid MP3 Layer III frames were found in this file.',
    );
  }
  return ParsedMp3(
    bytes: bytes,
    audioStart: audioStart,
    audioEnd: audioEnd,
    id3v2Size: id3v2Size,
    id3v2Bytes: Uint8List.fromList(bytes.sublist(0, audioStart)),
    hasId3v1: hasId3v1,
    hasVbrHeader: hasVbrHeader,
    frames: frames,
  );
}

/// Inspects MP3 stream details and duration.
Mp3AudioInfo inspectMp3(Uint8List bytes) {
  final parsed = parseMp3(bytes);
  final frames = parsed.frames;
  final first = frames.first;
  final duration = parsed.durationSeconds;
  final bitrates = frames.map((frame) => frame.bitrateKbps).toSet();
  final audioBytes = frames.fold<int>(0, (sum, frame) => sum + frame.length);
  final averageBitrate = duration > 0 ? audioBytes * 8 / 1000 / duration : 0.0;
  return Mp3AudioInfo(
    fileSizeBytes: bytes.length,
    frameCount: frames.length,
    durationSeconds: duration,
    averageBitrateKbps: averageBitrate,
    constantBitrateKbps: bitrates.length == 1 ? first.bitrateKbps : null,
    sampleRate: first.sampleRate,
    channels: first.channels,
    version: first.version,
    hasId3v2: parsed.id3v2Size > 0,
    id3v2Size: parsed.id3v2Size,
    hasId3v1: parsed.hasId3v1,
    hasVbrHeader: parsed.hasVbrHeader,
  );
}

Uint8List _buildOutput(
  ParsedMp3 parsed,
  List<Mp3Frame> frames, {
  Uint8List? prefix,
}) {
  final builder = BytesBuilder(copy: false);
  if (prefix != null && prefix.isNotEmpty) builder.add(prefix);
  for (final frame in frames) {
    builder.add(
      Uint8List.sublistView(
        parsed.bytes,
        frame.offset,
        frame.offset + frame.length,
      ),
    );
  }
  return builder.toBytes();
}

/// Cuts MP3 frames overlapping the requested time range without re-encoding.
Uint8List cutMp3(
  Uint8List bytes, {
  required double startSeconds,
  required double endSeconds,
}) {
  if (!startSeconds.isFinite || !endSeconds.isFinite) {
    throw ArgumentError('Start and end times must be finite numbers.');
  }
  if (startSeconds < 0) {
    throw ArgumentError('Start time cannot be negative.');
  }
  if (endSeconds <= startSeconds) {
    throw ArgumentError('End time must be after start time.');
  }
  final parsed = parseMp3(bytes);
  final duration = parsed.durationSeconds;
  if (startSeconds >= duration - 1e-9) {
    throw ArgumentError('Start time is beyond the end of the audio.');
  }
  final end = math.min(endSeconds, duration);
  final selected = <Mp3Frame>[];
  var cursor = 0.0;
  for (final frame in parsed.frames) {
    final frameStart = cursor;
    final frameEnd = cursor + frame.durationSeconds;
    cursor = frameEnd;
    if (frameEnd <= startSeconds + 1e-9) continue;
    if (frameStart >= end - 1e-9) break;
    selected.add(frame);
  }
  if (selected.isEmpty) {
    throw ArgumentError(
      'The selected time range does not include any audio frames.',
    );
  }
  return _buildOutput(parsed, selected, prefix: parsed.id3v2Bytes);
}

/// Concatenates frames from multiple MP3 files without re-encoding.
Uint8List mergeMp3(List<Uint8List> files) {
  if (files.length < 2) {
    throw ArgumentError('Select at least two MP3 files to merge.');
  }
  final parsedFiles = files.map(parseMp3).toList();
  Uint8List? prefix;
  for (final parsed in parsedFiles) {
    if (prefix == null && parsed.id3v2Bytes.isNotEmpty) {
      prefix = parsed.id3v2Bytes;
    }
  }
  final builder = BytesBuilder(copy: false);
  if (prefix != null && prefix.isNotEmpty) builder.add(prefix);
  for (final parsed in parsedFiles) {
    for (final frame in parsed.frames) {
      builder.add(
        Uint8List.sublistView(
          parsed.bytes,
          frame.offset,
          frame.offset + frame.length,
        ),
      );
    }
  }
  return builder.toBytes();
}

/// Splits an MP3 into frame-aligned segments of at most [segmentSeconds].
List<Uint8List> splitMp3(Uint8List bytes, {required double segmentSeconds}) {
  if (!segmentSeconds.isFinite || segmentSeconds <= 0) {
    throw ArgumentError('Segment length must be greater than 0.');
  }
  final parsed = parseMp3(bytes);
  final segments = <List<Mp3Frame>>[];
  var current = <Mp3Frame>[];
  var currentDuration = 0.0;
  for (final frame in parsed.frames) {
    final duration = frame.durationSeconds;
    if (current.isNotEmpty &&
        currentDuration + duration > segmentSeconds + 1e-9) {
      segments.add(current);
      current = <Mp3Frame>[];
      currentDuration = 0.0;
    }
    current.add(frame);
    currentDuration += duration;
  }
  if (current.isNotEmpty) segments.add(current);
  return [
    for (final segment in segments)
      _buildOutput(parsed, segment, prefix: parsed.id3v2Bytes),
  ];
}

/// Removes ID3 tags from an MP3 while keeping all audio frames.
Uint8List stripMp3Tags(Uint8List bytes) {
  final parsed = parseMp3(bytes);
  return _buildOutput(parsed, parsed.frames);
}

/// Parses `seconds`, `mm:ss`, or `hh:mm:ss` (fractional seconds allowed).
double parseMp3Time(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) {
    throw const FormatException('Enter a time in seconds or mm:ss.');
  }
  final parts = trimmed.split(':');
  if (parts.length > 3) {
    throw FormatException('Invalid time "$input".');
  }
  var total = 0.0;
  for (var index = 0; index < parts.length; index++) {
    final part = parts[index].trim();
    final value = double.tryParse(part);
    if (value == null || !value.isFinite || value < 0) {
      throw FormatException('Invalid time "$input".');
    }
    if (index > 0 && value >= 60) {
      throw FormatException('Minutes and seconds must be below 60.');
    }
    total = total * 60 + value;
  }
  return total;
}

/// Formats a duration as `mm:ss.mmm` or `hh:mm:ss.mmm`.
String formatMp3Duration(double seconds, {bool includeMilliseconds = true}) {
  final safe = !seconds.isFinite || seconds < 0 ? 0.0 : seconds;
  final totalMs = (safe * 1000).round();
  final ms = totalMs % 1000;
  final totalSeconds = totalMs ~/ 1000;
  final s = totalSeconds % 60;
  final totalMinutes = totalSeconds ~/ 60;
  final m = totalMinutes % 60;
  final h = totalMinutes ~/ 60;
  final core = h > 0
      ? '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}'
      : '${totalMinutes.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  return includeMilliseconds ? '$core.${ms.toString().padLeft(3, '0')}' : core;
}
