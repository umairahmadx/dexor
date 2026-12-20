import 'dart:convert';
import 'dart:typed_data';

import 'audio_time.dart';

class WavInfo {
  const WavInfo({
    required this.fileSizeBytes,
    required this.audioFormat,
    required this.formatName,
    required this.channels,
    required this.sampleRate,
    required this.bitsPerSample,
    required this.blockAlign,
    required this.byteRate,
    required this.dataSizeBytes,
    required this.frameCount,
    required this.durationSeconds,
  });

  final int fileSizeBytes;
  final int audioFormat;
  final String formatName;
  final int channels;
  final int sampleRate;
  final int bitsPerSample;
  final int blockAlign;
  final int byteRate;
  final int dataSizeBytes;
  final int frameCount;
  final double durationSeconds;

  String get durationLabel => formatAudioDuration(durationSeconds);

  String get formatLabel => '$bitsPerSample-bit $formatName';

  String get channelLabel => switch (channels) {
    1 => 'Mono',
    2 => 'Stereo',
    _ => '$channels channels',
  };

  String get bitrateLabel {
    final kbps = byteRate * 8 / 1000;
    if (kbps >= 1000) return '${(kbps / 1000).toStringAsFixed(2)} Mbps';
    return '${kbps.toStringAsFixed(kbps == kbps.roundToDouble() ? 0 : 1)} kbps';
  }
}

class _ParsedWav {
  const _ParsedWav({
    required this.audioFormat,
    required this.channels,
    required this.sampleRate,
    required this.bitsPerSample,
    required this.blockAlign,
    required this.byteRate,
    required this.fmtPayload,
    required this.dataBytes,
  });

  final int audioFormat;
  final int channels;
  final int sampleRate;
  final int bitsPerSample;
  final int blockAlign;
  final int byteRate;
  final Uint8List fmtPayload;
  final Uint8List dataBytes;

  int get frameCount => dataBytes.length ~/ blockAlign;

  double get durationSeconds => frameCount == 0 ? 0 : frameCount / sampleRate;
}

int _readUint16LE(Uint8List bytes, int offset) =>
    bytes[offset] | (bytes[offset + 1] << 8);

int _readUint32LE(Uint8List bytes, int offset) =>
    bytes[offset] |
    (bytes[offset + 1] << 8) |
    (bytes[offset + 2] << 16) |
    (bytes[offset + 3] << 24);

String _ascii(Uint8List bytes, int offset, int length) => latin1.decode(
  Uint8List.sublistView(bytes, offset, offset + length),
  allowInvalid: true,
);

Uint8List _uint32LE(int value) => Uint8List.fromList([
  value & 0xFF,
  (value >> 8) & 0xFF,
  (value >> 16) & 0xFF,
  (value >> 24) & 0xFF,
]);

_ParsedWav _parseWav(Uint8List bytes) {
  if (bytes.length < 12 ||
      _ascii(bytes, 0, 4) != 'RIFF' ||
      _ascii(bytes, 8, 4) != 'WAVE') {
    throw const FormatException('Not a valid WAV file.');
  }
  var offset = 12;
  Uint8List? fmtPayload;
  final dataBuilder = BytesBuilder(copy: false);
  var hasData = false;
  while (offset + 8 <= bytes.length) {
    final chunkId = _ascii(bytes, offset, 4);
    final chunkSize = _readUint32LE(bytes, offset + 4);
    final dataStart = offset + 8;
    final dataEnd = dataStart + chunkSize;
    if (dataEnd > bytes.length) {
      throw const FormatException(
        'WAV chunk extends past the end of the file.',
      );
    }
    if (chunkId == 'fmt ') {
      fmtPayload = Uint8List.fromList(
        Uint8List.sublistView(bytes, dataStart, dataEnd),
      );
    } else if (chunkId == 'data') {
      hasData = true;
      dataBuilder.add(Uint8List.sublistView(bytes, dataStart, dataEnd));
    }
    offset = dataEnd + (chunkSize.isOdd ? 1 : 0);
  }
  if (fmtPayload == null) {
    throw const FormatException('WAV file is missing a fmt chunk.');
  }
  if (!hasData) {
    throw const FormatException('WAV file is missing a data chunk.');
  }
  if (fmtPayload.length < 16) {
    throw const FormatException('Invalid WAV fmt chunk.');
  }
  final rawFormat = _readUint16LE(fmtPayload, 0);
  final channels = _readUint16LE(fmtPayload, 2);
  final sampleRate = _readUint32LE(fmtPayload, 4);
  var byteRate = _readUint32LE(fmtPayload, 8);
  final fmtBlockAlign = _readUint16LE(fmtPayload, 12);
  final bitsPerSample = _readUint16LE(fmtPayload, 14);
  var audioFormat = rawFormat;
  if (rawFormat == 0xFFFE) {
    if (fmtPayload.length < 40) {
      throw const FormatException('Invalid WAV extensible fmt chunk.');
    }
    audioFormat = _readUint16LE(fmtPayload, 24);
  }
  if (audioFormat != 1 && audioFormat != 3) {
    throw FormatException(
      'Unsupported WAV encoding ($rawFormat). Only PCM and IEEE float WAV files are supported.',
    );
  }
  if (channels <= 0 || sampleRate <= 0 || bitsPerSample <= 0) {
    throw const FormatException('Invalid WAV format values.');
  }
  if (bitsPerSample % 8 != 0) {
    throw const FormatException('WAV bit depth must be a multiple of 8.');
  }
  final computedAlign = channels * (bitsPerSample ~/ 8);
  final blockAlign = fmtBlockAlign > 0 ? fmtBlockAlign : computedAlign;
  if (blockAlign < computedAlign) {
    throw const FormatException('Invalid WAV block alignment.');
  }
  if (byteRate <= 0) byteRate = sampleRate * blockAlign;
  return _ParsedWav(
    audioFormat: audioFormat,
    channels: channels,
    sampleRate: sampleRate,
    bitsPerSample: bitsPerSample,
    blockAlign: blockAlign,
    byteRate: byteRate,
    fmtPayload: fmtPayload,
    dataBytes: dataBuilder.toBytes(),
  );
}

/// Inspects a PCM or IEEE float WAV file.
WavInfo inspectWav(Uint8List bytes) {
  final parsed = _parseWav(bytes);
  return WavInfo(
    fileSizeBytes: bytes.length,
    audioFormat: parsed.audioFormat,
    formatName: parsed.audioFormat == 1 ? 'PCM' : 'IEEE Float',
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    dataSizeBytes: parsed.dataBytes.length,
    frameCount: parsed.frameCount,
    durationSeconds: parsed.durationSeconds,
  );
}

Uint8List _buildWav(_ParsedWav source, Uint8List dataBytes) {
  final fmt = source.fmtPayload;
  final fmtPadding = fmt.length.isOdd ? 1 : 0;
  final dataPadding = dataBytes.length.isOdd ? 1 : 0;
  final riffSize =
      4 + 8 + fmt.length + fmtPadding + 8 + dataBytes.length + dataPadding;
  final output = BytesBuilder(copy: false);
  output.add(ascii.encode('RIFF'));
  output.add(_uint32LE(riffSize));
  output.add(ascii.encode('WAVE'));
  output.add(ascii.encode('fmt '));
  output.add(_uint32LE(fmt.length));
  output.add(fmt);
  if (fmtPadding == 1) output.addByte(0);
  output.add(ascii.encode('data'));
  output.add(_uint32LE(dataBytes.length));
  output.add(dataBytes);
  if (dataPadding == 1) output.addByte(0);
  return output.toBytes();
}

/// Cuts a WAV file between [startSeconds] and [endSeconds] at sample boundaries.
Uint8List cutWav(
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
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  final duration = parsed.durationSeconds;
  if (startSeconds >= duration - 1e-12) {
    throw ArgumentError('Start time is beyond the end of the audio.');
  }
  final clampedEnd = endSeconds < duration ? endSeconds : duration;
  var startFrame = (startSeconds * parsed.sampleRate).floor();
  if (startFrame < 0) startFrame = 0;
  if (startFrame >= parsed.frameCount) startFrame = parsed.frameCount - 1;
  var endFrame = (clampedEnd * parsed.sampleRate).ceil();
  if (endFrame > parsed.frameCount) endFrame = parsed.frameCount;
  if (endFrame <= startFrame) {
    throw ArgumentError(
      'The selected time range does not include any audio samples.',
    );
  }
  final dataStart = startFrame * parsed.blockAlign;
  final dataEnd = endFrame * parsed.blockAlign;
  final sliced = Uint8List.fromList(
    Uint8List.sublistView(parsed.dataBytes, dataStart, dataEnd),
  );
  return _buildWav(parsed, sliced);
}

/// Concatenates compatible PCM or IEEE float WAV files.
Uint8List mergeWavs(List<Uint8List> files) {
  if (files.length < 2) {
    throw ArgumentError('Select at least two WAV files to merge.');
  }
  final parsedFiles = files.map(_parseWav).toList(growable: false);
  final first = parsedFiles.first;
  for (final parsed in parsedFiles) {
    if (parsed.audioFormat != first.audioFormat ||
        parsed.channels != first.channels ||
        parsed.sampleRate != first.sampleRate ||
        parsed.bitsPerSample != first.bitsPerSample ||
        parsed.blockAlign != first.blockAlign) {
      throw ArgumentError(
        'All WAV files must share the same sample rate, channel count, bit depth, and encoding.',
      );
    }
    if (parsed.frameCount == 0) {
      throw ArgumentError('One of the WAV files contains no audio samples.');
    }
  }
  final builder = BytesBuilder(copy: false);
  for (final parsed in parsedFiles) {
    builder.add(
      Uint8List.sublistView(
        parsed.dataBytes,
        0,
        parsed.frameCount * parsed.blockAlign,
      ),
    );
  }
  return _buildWav(first, builder.toBytes());
}
