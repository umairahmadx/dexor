import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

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

/// Splits a WAV file into sample-aligned segments of at most [segmentSeconds].
List<Uint8List> splitWav(Uint8List bytes, {required double segmentSeconds}) {
  if (!segmentSeconds.isFinite || segmentSeconds <= 0) {
    throw ArgumentError('Segment length must be greater than 0.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (segmentSeconds >= parsed.durationSeconds - 1e-12) {
    return [
      _buildWav(
        parsed,
        Uint8List.fromList(
          Uint8List.sublistView(
            parsed.dataBytes,
            0,
            parsed.frameCount * parsed.blockAlign,
          ),
        ),
      ),
    ];
  }
  var framesPerSegment = ((segmentSeconds * parsed.sampleRate) + 1e-9).floor();
  if (framesPerSegment < 1) framesPerSegment = 1;
  final segments = <Uint8List>[];
  for (var start = 0; start < parsed.frameCount; start += framesPerSegment) {
    final end = start + framesPerSegment < parsed.frameCount
        ? start + framesPerSegment
        : parsed.frameCount;
    final data = Uint8List.fromList(
      Uint8List.sublistView(
        parsed.dataBytes,
        start * parsed.blockAlign,
        end * parsed.blockAlign,
      ),
    );
    segments.add(_buildWav(parsed, data));
  }
  return segments;
}

/// Reverses WAV audio frames while preserving the sample format.
Uint8List reverseWav(Uint8List bytes) {
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  final blockAlign = parsed.blockAlign;
  final data = Uint8List.fromList(
    Uint8List.sublistView(parsed.dataBytes, 0, parsed.frameCount * blockAlign),
  );
  for (
    var left = 0, right = parsed.frameCount - 1;
    left < right;
    left++, right--
  ) {
    final leftOffset = left * blockAlign;
    final rightOffset = right * blockAlign;
    for (var byteIndex = 0; byteIndex < blockAlign; byteIndex++) {
      final temp = data[leftOffset + byteIndex];
      data[leftOffset + byteIndex] = data[rightOffset + byteIndex];
      data[rightOffset + byteIndex] = temp;
    }
  }
  return _buildWav(parsed, data);
}

double _readNormalizedSample(
  Uint8List data,
  ByteData view,
  int offset,
  int audioFormat,
  int bitsPerSample,
) {
  if (audioFormat == 3) {
    return bitsPerSample == 32
        ? view.getFloat32(offset, Endian.little)
        : view.getFloat64(offset, Endian.little);
  }
  if (bitsPerSample == 8) {
    return ((data[offset] & 0xFF) - 128) / 128.0;
  }
  if (bitsPerSample == 16) {
    return view.getInt16(offset, Endian.little) / 32768.0;
  }
  if (bitsPerSample == 24) {
    var value =
        (data[offset] & 0xFF) |
        ((data[offset + 1] & 0xFF) << 8) |
        ((data[offset + 2] & 0xFF) << 16);
    if ((value & 0x800000) != 0) value -= 0x1000000;
    return value / 8388608.0;
  }
  if (bitsPerSample == 32) {
    return view.getInt32(offset, Endian.little) / 2147483648.0;
  }
  throw StateError('Unsupported PCM bit depth: $bitsPerSample.');
}

int _clampInt(int value, int min, int max) {
  if (value < min) return min;
  if (value > max) return max;
  return value;
}

void _writeNormalizedSample(
  Uint8List data,
  ByteData view,
  int offset,
  int audioFormat,
  int bitsPerSample,
  double value,
) {
  final finite = value.isFinite ? value : 0.0;
  final safe = finite.clamp(-1.0, 1.0).toDouble();
  if (audioFormat == 3) {
    if (bitsPerSample == 32) {
      view.setFloat32(offset, safe, Endian.little);
    } else {
      view.setFloat64(offset, safe, Endian.little);
    }
    return;
  }
  if (bitsPerSample == 8) {
    final sample = _clampInt((safe * 127.0 + 128.0).round(), 0, 255);
    data[offset] = sample;
    return;
  }
  if (bitsPerSample == 16) {
    final sample = _clampInt((safe * 32767.0).round(), -32768, 32767);
    view.setInt16(offset, sample, Endian.little);
    return;
  }
  if (bitsPerSample == 24) {
    final sample = _clampInt((safe * 8388607.0).round(), -8388608, 8388607);
    final encoded = sample < 0 ? sample + 0x1000000 : sample;
    data[offset] = encoded & 0xFF;
    data[offset + 1] = (encoded >> 8) & 0xFF;
    data[offset + 2] = (encoded >> 16) & 0xFF;
    return;
  }
  if (bitsPerSample == 32) {
    final sample = _clampInt(
      (safe * 2147483647.0).round(),
      -2147483648,
      2147483647,
    );
    view.setInt32(offset, sample, Endian.little);
    return;
  }
  throw StateError('Unsupported PCM bit depth: $bitsPerSample.');
}

/// Peak-normalizes a PCM or IEEE float WAV to [targetPeak] (0–1 full scale).
Uint8List normalizeWav(Uint8List bytes, {double targetPeak = 1.0}) {
  if (!targetPeak.isFinite || targetPeak <= 0 || targetPeak > 1) {
    throw ArgumentError('Target peak must be greater than 0 and at most 1.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  final supported =
      (parsed.audioFormat == 1 &&
          (parsed.bitsPerSample == 8 ||
              parsed.bitsPerSample == 16 ||
              parsed.bitsPerSample == 24 ||
              parsed.bitsPerSample == 32)) ||
      (parsed.audioFormat == 3 &&
          (parsed.bitsPerSample == 32 || parsed.bitsPerSample == 64));
  if (!supported) {
    throw ArgumentError(
      'Normalization supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  final dataLength = parsed.frameCount * parsed.blockAlign;
  final data = Uint8List.fromList(
    Uint8List.sublistView(parsed.dataBytes, 0, dataLength),
  );
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final view = ByteData.sublistView(data);
  double peak = 0;
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final offset = frameOffset + channel * bytesPerSample;
      final magnitude = _readNormalizedSample(
        data,
        view,
        offset,
        parsed.audioFormat,
        parsed.bitsPerSample,
      ).abs();
      if (magnitude.isFinite && magnitude > peak) peak = magnitude;
    }
  }
  if (peak <= 0) return Uint8List.fromList(bytes);
  final gain = targetPeak / peak;
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final offset = frameOffset + channel * bytesPerSample;
      final sample = _readNormalizedSample(
        data,
        view,
        offset,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      _writeNormalizedSample(
        data,
        view,
        offset,
        parsed.audioFormat,
        parsed.bitsPerSample,
        sample * gain,
      );
    }
  }
  return _buildWav(parsed, data);
}

bool _supportsSampleProcessing(_ParsedWav parsed) =>
    (parsed.audioFormat == 1 &&
        (parsed.bitsPerSample == 8 ||
            parsed.bitsPerSample == 16 ||
            parsed.bitsPerSample == 24 ||
            parsed.bitsPerSample == 32)) ||
    (parsed.audioFormat == 3 &&
        (parsed.bitsPerSample == 32 || parsed.bitsPerSample == 64));

/// Removes leading and trailing audio frames quieter than [thresholdDb].
Uint8List trimWavSilence(Uint8List bytes, {double thresholdDb = -50}) {
  if (!thresholdDb.isFinite || thresholdDb > 0 || thresholdDb < -120) {
    throw ArgumentError('Silence threshold must be between -120 dB and 0 dB.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Silence trimming supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  final threshold = math.pow(10, thresholdDb / 20).toDouble();
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final view = ByteData.sublistView(parsed.dataBytes);
  bool frameIsSilent(int frame) {
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final offset = frameOffset + channel * bytesPerSample;
      final sample = _readNormalizedSample(
        parsed.dataBytes,
        view,
        offset,
        parsed.audioFormat,
        parsed.bitsPerSample,
      ).abs();
      if (sample.isFinite && sample > threshold) return false;
    }
    return true;
  }

  var first = 0;
  while (first < parsed.frameCount && frameIsSilent(first)) {
    first++;
  }
  if (first == parsed.frameCount) {
    throw ArgumentError(
      'The WAV file contains only silence at this threshold.',
    );
  }
  var last = parsed.frameCount - 1;
  while (last > first && frameIsSilent(last)) {
    last--;
  }
  if (first == 0 && last == parsed.frameCount - 1) {
    return Uint8List.fromList(bytes);
  }
  final data = Uint8List.fromList(
    Uint8List.sublistView(
      parsed.dataBytes,
      first * parsed.blockAlign,
      (last + 1) * parsed.blockAlign,
    ),
  );
  return _buildWav(parsed, data);
}

Uint8List _buildPcmFmtPayload(
  int audioFormat,
  int channels,
  int sampleRate,
  int bitsPerSample,
) {
  final blockAlign = channels * (bitsPerSample ~/ 8);
  final byteRate = sampleRate * blockAlign;
  final data = ByteData(16);
  data.setUint16(0, audioFormat, Endian.little);
  data.setUint16(2, channels, Endian.little);
  data.setUint32(4, sampleRate, Endian.little);
  data.setUint32(8, byteRate, Endian.little);
  data.setUint16(12, blockAlign, Endian.little);
  data.setUint16(14, bitsPerSample, Endian.little);
  return data.buffer.asUint8List();
}

/// Converts a mono or stereo WAV file to [targetChannels] (1 or 2).
Uint8List convertWavChannels(Uint8List bytes, {required int targetChannels}) {
  if (targetChannels != 1 && targetChannels != 2) {
    throw ArgumentError('Target channels must be 1 (mono) or 2 (stereo).');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (parsed.channels > 2) {
    throw ArgumentError('Only mono and stereo WAV files are supported.');
  }
  if (parsed.channels == targetChannels) {
    return Uint8List.fromList(bytes);
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Channel conversion supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final targetBlockAlign = targetChannels * bytesPerSample;
  final output = Uint8List(parsed.frameCount * targetBlockAlign);
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final outputView = ByteData.sublistView(output);
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    final outputOffset = frame * targetBlockAlign;
    if (targetChannels == 1) {
      final left = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        frameOffset,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      final right = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        frameOffset + bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      _writeNormalizedSample(
        output,
        outputView,
        outputOffset,
        parsed.audioFormat,
        parsed.bitsPerSample,
        (left + right) / 2,
      );
    } else {
      final mono = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        frameOffset,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      _writeNormalizedSample(
        output,
        outputView,
        outputOffset,
        parsed.audioFormat,
        parsed.bitsPerSample,
        mono,
      );
      _writeNormalizedSample(
        output,
        outputView,
        outputOffset + bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
        mono,
      );
    }
  }
  final targetByteRate = parsed.sampleRate * targetBlockAlign;
  final converted = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: targetChannels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: targetBlockAlign,
    byteRate: targetByteRate,
    fmtPayload: _buildPcmFmtPayload(
      parsed.audioFormat,
      targetChannels,
      parsed.sampleRate,
      parsed.bitsPerSample,
    ),
    dataBytes: output,
  );
  return _buildWav(converted, output);
}

/// Applies linear fade-in and fade-out ramps to a PCM or IEEE float WAV file.
Uint8List fadeWav(
  Uint8List bytes, {
  double fadeInSeconds = 0,
  double fadeOutSeconds = 0,
}) {
  if (!fadeInSeconds.isFinite || !fadeOutSeconds.isFinite) {
    throw ArgumentError('Fade durations must be finite numbers.');
  }
  if (fadeInSeconds < 0 || fadeOutSeconds < 0) {
    throw ArgumentError('Fade durations cannot be negative.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (fadeInSeconds == 0 && fadeOutSeconds == 0) {
    return Uint8List.fromList(bytes);
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Fading supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  final duration = parsed.durationSeconds;
  var fadeInFrames = fadeInSeconds >= duration
      ? parsed.frameCount
      : (fadeInSeconds * parsed.sampleRate).round();
  if (fadeInFrames > parsed.frameCount) fadeInFrames = parsed.frameCount;
  var fadeOutFrames = fadeOutSeconds >= duration
      ? parsed.frameCount
      : (fadeOutSeconds * parsed.sampleRate).round();
  if (fadeOutFrames > parsed.frameCount) fadeOutFrames = parsed.frameCount;
  if (fadeInFrames == 0 && fadeOutFrames == 0) {
    return Uint8List.fromList(bytes);
  }
  final dataLength = parsed.frameCount * parsed.blockAlign;
  final data = Uint8List.fromList(
    Uint8List.sublistView(parsed.dataBytes, 0, dataLength),
  );
  final view = ByteData.sublistView(data);
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    var gain = 1.0;
    if (fadeInFrames > 0 && frame < fadeInFrames) {
      gain *= frame / fadeInFrames;
    }
    if (fadeOutFrames > 0 && frame >= parsed.frameCount - fadeOutFrames) {
      final remaining = parsed.frameCount - 1 - frame;
      gain *= remaining / fadeOutFrames;
    }
    if (gain >= 1.0) continue;
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final offset = frameOffset + channel * bytesPerSample;
      final sample = _readNormalizedSample(
        data,
        view,
        offset,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      _writeNormalizedSample(
        data,
        view,
        offset,
        parsed.audioFormat,
        parsed.bitsPerSample,
        sample * gain,
      );
    }
  }
  return _buildWav(parsed, data);
}

class WavSampleFormat {
  const WavSampleFormat({
    required this.audioFormat,
    required this.bitsPerSample,
    required this.label,
  });

  final int audioFormat;
  final int bitsPerSample;
  final String label;
}

const wavSampleFormats = <WavSampleFormat>[
  WavSampleFormat(audioFormat: 1, bitsPerSample: 8, label: '8-bit PCM'),
  WavSampleFormat(audioFormat: 1, bitsPerSample: 16, label: '16-bit PCM'),
  WavSampleFormat(audioFormat: 1, bitsPerSample: 24, label: '24-bit PCM'),
  WavSampleFormat(audioFormat: 1, bitsPerSample: 32, label: '32-bit PCM'),
  WavSampleFormat(audioFormat: 3, bitsPerSample: 32, label: '32-bit float'),
  WavSampleFormat(audioFormat: 3, bitsPerSample: 64, label: '64-bit float'),
];

/// Converts a WAV file between supported PCM and IEEE float sample formats.
Uint8List convertWavBitDepth(
  Uint8List bytes, {
  required int audioFormat,
  required int bitsPerSample,
}) {
  final targetSupported =
      (audioFormat == 1 &&
          (bitsPerSample == 8 ||
              bitsPerSample == 16 ||
              bitsPerSample == 24 ||
              bitsPerSample == 32)) ||
      (audioFormat == 3 && (bitsPerSample == 32 || bitsPerSample == 64));
  if (!targetSupported) {
    throw ArgumentError(
      'Target format must be 8/16/24/32-bit PCM or 32/64-bit IEEE float.',
    );
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Conversion supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (parsed.audioFormat == audioFormat &&
      parsed.bitsPerSample == bitsPerSample) {
    return Uint8List.fromList(bytes);
  }
  final sourceBytesPerSample = parsed.bitsPerSample ~/ 8;
  final targetBytesPerSample = bitsPerSample ~/ 8;
  final targetBlockAlign = parsed.channels * targetBytesPerSample;
  final output = Uint8List(parsed.frameCount * targetBlockAlign);
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final outputView = ByteData.sublistView(output);
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final inputFrameOffset = frame * parsed.blockAlign;
    final outputFrameOffset = frame * targetBlockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final sample = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        inputFrameOffset + channel * sourceBytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      _writeNormalizedSample(
        output,
        outputView,
        outputFrameOffset + channel * targetBytesPerSample,
        audioFormat,
        bitsPerSample,
        sample,
      );
    }
  }
  final converted = _ParsedWav(
    audioFormat: audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: bitsPerSample,
    blockAlign: targetBlockAlign,
    byteRate: parsed.sampleRate * targetBlockAlign,
    fmtPayload: _buildPcmFmtPayload(
      audioFormat,
      parsed.channels,
      parsed.sampleRate,
      bitsPerSample,
    ),
    dataBytes: output,
  );
  return _buildWav(converted, output);
}

/// Resamples a PCM or IEEE float WAV file with linear interpolation.
Uint8List resampleWav(Uint8List bytes, {required int targetSampleRate}) {
  if (targetSampleRate <= 0 || targetSampleRate > 1000000) {
    throw ArgumentError('Target sample rate must be between 1 and 1000000 Hz.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Resampling supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (parsed.sampleRate == targetSampleRate) {
    return Uint8List.fromList(bytes);
  }
  final outputFrameCount =
      (parsed.frameCount * targetSampleRate / parsed.sampleRate).round();
  if (outputFrameCount < 1) {
    throw ArgumentError(
      'Target sample rate produces no output frames for this WAV.',
    );
  }
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final targetBlockAlign = parsed.channels * bytesPerSample;
  final output = Uint8List(outputFrameCount * targetBlockAlign);
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final outputView = ByteData.sublistView(output);
  for (var frame = 0; frame < outputFrameCount; frame++) {
    final numerator = frame * parsed.sampleRate;
    final index0 = numerator ~/ targetSampleRate;
    final remainder = numerator % targetSampleRate;
    final frac = remainder / targetSampleRate;
    final index1 = index0 + 1 < parsed.frameCount
        ? index0 + 1
        : parsed.frameCount - 1;
    final offset0 = index0 * parsed.blockAlign;
    final offset1 = index1 * parsed.blockAlign;
    final outputOffset = frame * targetBlockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final sample0 = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        offset0 + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      double interpolated;
      if (index0 == index1 || frac == 0) {
        interpolated = sample0;
      } else {
        final sample1 = _readNormalizedSample(
          parsed.dataBytes,
          inputView,
          offset1 + channel * bytesPerSample,
          parsed.audioFormat,
          parsed.bitsPerSample,
        );
        interpolated = sample0 + (sample1 - sample0) * frac;
      }
      _writeNormalizedSample(
        output,
        outputView,
        outputOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
        interpolated,
      );
    }
  }
  final resampled = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: targetSampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: targetBlockAlign,
    byteRate: targetSampleRate * targetBlockAlign,
    fmtPayload: _buildPcmFmtPayload(
      parsed.audioFormat,
      parsed.channels,
      targetSampleRate,
      parsed.bitsPerSample,
    ),
    dataBytes: output,
  );
  return _buildWav(resampled, output);
}

/// Repeats all frames of a WAV file [repetitions] times without re-encoding.
Uint8List loopWav(Uint8List bytes, {required int repetitions}) {
  if (repetitions < 1 || repetitions > 100) {
    throw ArgumentError('Repetitions must be between 1 and 100.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (repetitions == 1) return Uint8List.fromList(bytes);
  final frameBytes = parsed.frameCount * parsed.blockAlign;
  final source = Uint8List.sublistView(parsed.dataBytes, 0, frameBytes);
  final output = Uint8List(frameBytes * repetitions);
  for (var index = 0; index < repetitions; index++) {
    output.setRange(index * frameBytes, (index + 1) * frameBytes, source);
  }
  final looped = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(looped, output);
}

/// Mixes two compatible WAV files sample-by-sample, padding the shorter file.
Uint8List mixWavs(
  Uint8List firstBytes,
  Uint8List secondBytes, {
  double firstGain = 1.0,
  double secondGain = 1.0,
  bool normalize = false,
}) {
  void validateGain(double gain, String label) {
    if (!gain.isFinite || gain < 0 || gain > 10) {
      throw ArgumentError('$label must be between 0 and 10.');
    }
  }

  validateGain(firstGain, 'Track A gain');
  validateGain(secondGain, 'Track B gain');
  final first = _parseWav(firstBytes);
  final second = _parseWav(secondBytes);
  if (first.audioFormat != second.audioFormat ||
      first.channels != second.channels ||
      first.sampleRate != second.sampleRate ||
      first.bitsPerSample != second.bitsPerSample ||
      first.blockAlign != second.blockAlign) {
    throw ArgumentError(
      'Both WAV files must share the same sample rate, channel count, bit depth, and encoding.',
    );
  }
  if (first.frameCount == 0 || second.frameCount == 0) {
    throw ArgumentError('One of the WAV files contains no audio samples.');
  }
  if (!_supportsSampleProcessing(first)) {
    throw ArgumentError(
      'Mixing supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  final outputFrames = math.max(first.frameCount, second.frameCount);
  final bytesPerSample = first.bitsPerSample ~/ 8;
  final output = Uint8List(outputFrames * first.blockAlign);
  final firstView = ByteData.sublistView(first.dataBytes);
  final secondView = ByteData.sublistView(second.dataBytes);
  final outputView = ByteData.sublistView(output);

  double mixedSample(int frame, int channel) {
    var sample = 0.0;
    if (frame < first.frameCount) {
      sample +=
          _readNormalizedSample(
            first.dataBytes,
            firstView,
            frame * first.blockAlign + channel * bytesPerSample,
            first.audioFormat,
            first.bitsPerSample,
          ) *
          firstGain;
    }
    if (frame < second.frameCount) {
      sample +=
          _readNormalizedSample(
            second.dataBytes,
            secondView,
            frame * second.blockAlign + channel * bytesPerSample,
            second.audioFormat,
            second.bitsPerSample,
          ) *
          secondGain;
    }
    return sample;
  }

  var peak = 0.0;
  if (normalize) {
    for (var frame = 0; frame < outputFrames; frame++) {
      for (var channel = 0; channel < first.channels; channel++) {
        final magnitude = mixedSample(frame, channel).abs();
        if (magnitude > peak) peak = magnitude;
      }
    }
  }
  final scale = normalize ? (peak > 0 ? 1.0 / peak : 0.0) : 1.0;
  for (var frame = 0; frame < outputFrames; frame++) {
    final frameOffset = frame * first.blockAlign;
    for (var channel = 0; channel < first.channels; channel++) {
      _writeNormalizedSample(
        output,
        outputView,
        frameOffset + channel * bytesPerSample,
        first.audioFormat,
        first.bitsPerSample,
        mixedSample(frame, channel) * scale,
      );
    }
  }
  final mixed = _ParsedWav(
    audioFormat: first.audioFormat,
    channels: first.channels,
    sampleRate: first.sampleRate,
    bitsPerSample: first.bitsPerSample,
    blockAlign: first.blockAlign,
    byteRate: first.byteRate,
    fmtPayload: first.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(mixed, output);
}

enum WavToneWaveform { sine, square, triangle, sawtooth }

extension WavToneWaveformLabel on WavToneWaveform {
  String get label => switch (this) {
    WavToneWaveform.sine => 'Sine',
    WavToneWaveform.square => 'Square',
    WavToneWaveform.triangle => 'Triangle',
    WavToneWaveform.sawtooth => 'Sawtooth',
  };
}

double _waveformSample(WavToneWaveform waveform, double cycles) {
  final phase = 2 * math.pi * cycles;
  return switch (waveform) {
    WavToneWaveform.sine => math.sin(phase),
    WavToneWaveform.square => math.sin(phase) >= 0 ? 1.0 : -1.0,
    WavToneWaveform.triangle => 2 / math.pi * math.asin(math.sin(phase)),
    WavToneWaveform.sawtooth => 2 * (cycles % 1.0) - 1.0,
  };
}

/// Generates a PCM WAV file containing a simple periodic test tone.
Uint8List generateToneWav({
  double frequency = 440,
  double durationSeconds = 1.0,
  int sampleRate = 44100,
  int channels = 1,
  int bitsPerSample = 16,
  WavToneWaveform waveform = WavToneWaveform.sine,
  double amplitude = 0.5,
}) {
  if (!frequency.isFinite || frequency <= 0) {
    throw ArgumentError('Frequency must be greater than 0 Hz.');
  }
  if (sampleRate <= 0 || sampleRate > 1000000) {
    throw ArgumentError('Sample rate must be between 1 and 1000000 Hz.');
  }
  if (frequency >= sampleRate / 2) {
    throw ArgumentError('Frequency must be below half the sample rate.');
  }
  if (!durationSeconds.isFinite ||
      durationSeconds <= 0 ||
      durationSeconds > 300) {
    throw ArgumentError('Duration must be between 0 and 300 seconds.');
  }
  if (channels != 1 && channels != 2) {
    throw ArgumentError('Channels must be 1 (mono) or 2 (stereo).');
  }
  if (bitsPerSample != 8 &&
      bitsPerSample != 16 &&
      bitsPerSample != 24 &&
      bitsPerSample != 32) {
    throw ArgumentError('Bit depth must be 8, 16, 24, or 32-bit PCM.');
  }
  if (!amplitude.isFinite || amplitude < 0 || amplitude > 1) {
    throw ArgumentError('Amplitude must be between 0 and 1.');
  }
  final frameCount = (durationSeconds * sampleRate).round();
  if (frameCount < 1) {
    throw ArgumentError(
      'Duration is too short to produce a sample at this sample rate.',
    );
  }
  final bytesPerSample = bitsPerSample ~/ 8;
  final blockAlign = channels * bytesPerSample;
  final data = Uint8List(frameCount * blockAlign);
  final view = ByteData.sublistView(data);
  for (var frame = 0; frame < frameCount; frame++) {
    final seconds = frame / sampleRate;
    final sample = amplitude * _waveformSample(waveform, frequency * seconds);
    final frameOffset = frame * blockAlign;
    for (var channel = 0; channel < channels; channel++) {
      _writeNormalizedSample(
        data,
        view,
        frameOffset + channel * bytesPerSample,
        1,
        bitsPerSample,
        sample,
      );
    }
  }
  final fmtPayload = _buildPcmFmtPayload(
    1,
    channels,
    sampleRate,
    bitsPerSample,
  );
  final tone = _ParsedWav(
    audioFormat: 1,
    channels: channels,
    sampleRate: sampleRate,
    bitsPerSample: bitsPerSample,
    blockAlign: blockAlign,
    byteRate: sampleRate * blockAlign,
    fmtPayload: fmtPayload,
    dataBytes: data,
  );
  return _buildWav(tone, data);
}

double gainFromDecibels(double gainDb) {
  if (!gainDb.isFinite || gainDb < -60 || gainDb > 24) {
    throw ArgumentError('Gain must be between -60 and +24 dB.');
  }
  return math.pow(10, gainDb / 20).toDouble();
}

/// Applies a linear gain derived from [gainDb] to a PCM or IEEE float WAV file.
Uint8List amplifyWav(Uint8List bytes, {double gainDb = 0}) {
  final gain = gainFromDecibels(gainDb);
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Volume adjustment supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (gainDb == 0) return Uint8List.fromList(bytes);
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final output = Uint8List(parsed.frameCount * parsed.blockAlign);
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final outputView = ByteData.sublistView(output);
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final sample = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      _writeNormalizedSample(
        output,
        outputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
        sample * gain,
      );
    }
  }
  final adjusted = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(adjusted, output);
}

void _validateDcOffsetInput(_ParsedWav parsed) {
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'DC offset removal supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
}

/// Measures the average normalized sample value (DC offset) per channel.
List<double> measureWavDcOffsets(Uint8List bytes) {
  final parsed = _parseWav(bytes);
  _validateDcOffsetInput(parsed);
  final offsets = List<double>.filled(parsed.channels, 0);
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final view = ByteData.sublistView(parsed.dataBytes);
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      offsets[channel] += _readNormalizedSample(
        parsed.dataBytes,
        view,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
    }
  }
  for (var channel = 0; channel < parsed.channels; channel++) {
    offsets[channel] /= parsed.frameCount;
  }
  return offsets;
}

/// Removes the per-channel DC offset from a PCM or IEEE float WAV file.
Uint8List removeWavDcOffset(Uint8List bytes) {
  final parsed = _parseWav(bytes);
  _validateDcOffsetInput(parsed);
  final offsets = measureWavDcOffsets(bytes);
  if (offsets.every((offset) => offset.abs() < 1e-12)) {
    return Uint8List.fromList(bytes);
  }
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final output = Uint8List(parsed.frameCount * parsed.blockAlign);
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final outputView = ByteData.sublistView(output);
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final sample = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      _writeNormalizedSample(
        output,
        outputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
        sample - offsets[channel],
      );
    }
  }
  final corrected = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(corrected, output);
}

enum WavWaveformStyle { ocean, neon, monochrome, sunset }

extension WavWaveformStyleInfo on WavWaveformStyle {
  String get label => switch (this) {
    WavWaveformStyle.ocean => 'Ocean',
    WavWaveformStyle.neon => 'Neon',
    WavWaveformStyle.monochrome => 'Monochrome',
    WavWaveformStyle.sunset => 'Sunset',
  };

  int get backgroundR => switch (this) {
    WavWaveformStyle.ocean => 15,
    WavWaveformStyle.neon => 10,
    WavWaveformStyle.monochrome => 255,
    WavWaveformStyle.sunset => 43,
  };

  int get backgroundG => switch (this) {
    WavWaveformStyle.ocean => 23,
    WavWaveformStyle.neon => 10,
    WavWaveformStyle.monochrome => 255,
    WavWaveformStyle.sunset => 17,
  };

  int get backgroundB => switch (this) {
    WavWaveformStyle.ocean => 42,
    WavWaveformStyle.neon => 20,
    WavWaveformStyle.monochrome => 255,
    WavWaveformStyle.sunset => 38,
  };

  int get waveR => switch (this) {
    WavWaveformStyle.ocean => 56,
    WavWaveformStyle.neon => 244,
    WavWaveformStyle.monochrome => 17,
    WavWaveformStyle.sunset => 251,
  };

  int get waveG => switch (this) {
    WavWaveformStyle.ocean => 189,
    WavWaveformStyle.neon => 63,
    WavWaveformStyle.monochrome => 24,
    WavWaveformStyle.sunset => 146,
  };

  int get waveB => switch (this) {
    WavWaveformStyle.ocean => 248,
    WavWaveformStyle.neon => 94,
    WavWaveformStyle.monochrome => 39,
    WavWaveformStyle.sunset => 60,
  };

  int get centerR => switch (this) {
    WavWaveformStyle.ocean => 51,
    WavWaveformStyle.neon => 63,
    WavWaveformStyle.monochrome => 203,
    WavWaveformStyle.sunset => 88,
  };

  int get centerG => switch (this) {
    WavWaveformStyle.ocean => 65,
    WavWaveformStyle.neon => 63,
    WavWaveformStyle.monochrome => 213,
    WavWaveformStyle.sunset => 28,
  };

  int get centerB => switch (this) {
    WavWaveformStyle.ocean => 85,
    WavWaveformStyle.neon => 80,
    WavWaveformStyle.monochrome => 225,
    WavWaveformStyle.sunset => 135,
  };
}

/// Renders a WAV file's waveform as a PNG image with a centered zero axis.
Uint8List generateWavWaveformPng(
  Uint8List bytes, {
  int width = 800,
  int height = 200,
  WavWaveformStyle style = WavWaveformStyle.ocean,
}) {
  if (width < 16 || width > 4096) {
    throw ArgumentError('Waveform width must be between 16 and 4096 pixels.');
  }
  if (height < 16 || height > 2048) {
    throw ArgumentError('Waveform height must be between 16 and 2048 pixels.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Waveform rendering supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final view = ByteData.sublistView(parsed.dataBytes);
  final minValues = List<double>.filled(width, 0);
  final maxValues = List<double>.filled(width, 0);
  for (var column = 0; column < width; column++) {
    var start = (column * parsed.frameCount) ~/ width;
    if (start >= parsed.frameCount) start = parsed.frameCount - 1;
    var end = ((column + 1) * parsed.frameCount) ~/ width;
    if (end <= start) end = start + 1;
    if (end > parsed.frameCount) end = parsed.frameCount;
    var minimum = double.infinity;
    var maximum = double.negativeInfinity;
    for (var frame = start; frame < end; frame++) {
      final frameOffset = frame * parsed.blockAlign;
      for (var channel = 0; channel < parsed.channels; channel++) {
        final sample = _readNormalizedSample(
          parsed.dataBytes,
          view,
          frameOffset + channel * bytesPerSample,
          parsed.audioFormat,
          parsed.bitsPerSample,
        );
        if (!sample.isFinite) continue;
        if (sample < minimum) minimum = sample;
        if (sample > maximum) maximum = sample;
      }
    }
    if (!minimum.isFinite || !maximum.isFinite) {
      minValues[column] = 0;
      maxValues[column] = 0;
    } else {
      minValues[column] = minimum.clamp(-1.0, 1.0);
      maxValues[column] = maximum.clamp(-1.0, 1.0);
    }
  }
  final image = img.Image(width: width, height: height, numChannels: 4);
  img.fill(
    image,
    color: img.ColorRgba8(
      style.backgroundR,
      style.backgroundG,
      style.backgroundB,
      255,
    ),
  );
  final centerY = height / 2.0;
  final padding = math.max(2, height ~/ 12);
  final halfHeight = math.max(1.0, height / 2.0 - padding);
  int mapY(double sample) =>
      (centerY - sample * halfHeight).round().clamp(0, height - 1);
  final centerColor = img.ColorRgba8(
    style.centerR,
    style.centerG,
    style.centerB,
    255,
  );
  final waveColor = img.ColorRgba8(style.waveR, style.waveG, style.waveB, 255);
  final axisY = mapY(0);
  for (var x = 0; x < width; x++) {
    image.setPixel(x, axisY, centerColor);
  }
  for (var x = 0; x < width; x++) {
    final topY = mapY(maxValues[x]);
    final bottomY = mapY(minValues[x]);
    final from = math.min(topY, bottomY);
    final to = math.max(topY, bottomY);
    for (var y = from; y <= to; y++) {
      image.setPixel(x, y, waveColor);
    }
  }
  return Uint8List.fromList(img.encodePng(image));
}

/// Applies a feedback echo/delay effect to a PCM or IEEE float WAV file.
Uint8List applyWavEcho(
  Uint8List bytes, {
  double delayMs = 250,
  double feedback = 0.35,
  double mix = 0.4,
}) {
  if (!delayMs.isFinite || delayMs <= 0 || delayMs > 5000) {
    throw ArgumentError(
      'Echo delay must be greater than 0 and at most 5000 ms.',
    );
  }
  if (!feedback.isFinite || feedback < 0 || feedback > 0.95) {
    throw ArgumentError('Echo feedback must be between 0 and 0.95.');
  }
  if (!mix.isFinite || mix < 0 || mix > 1) {
    throw ArgumentError('Echo wet mix must be between 0 and 1.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Echo supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (mix == 0) return Uint8List.fromList(bytes);
  final delayFrames = math.max(1, (delayMs * parsed.sampleRate / 1000).round());
  if (delayFrames > 2000000) {
    throw ArgumentError('Echo delay is too long for this sample rate.');
  }
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final output = Uint8List(parsed.frameCount * parsed.blockAlign);
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final outputView = ByteData.sublistView(output);
  final delayLines = [
    for (var channel = 0; channel < parsed.channels; channel++)
      List<double>.filled(delayFrames, 0),
  ];
  var writeIndex = 0;
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final dry = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      final delayed = delayLines[channel][writeIndex];
      _writeNormalizedSample(
        output,
        outputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
        dry + mix * delayed,
      );
      delayLines[channel][writeIndex] = dry + feedback * delayed;
    }
    writeIndex++;
    if (writeIndex == delayFrames) writeIndex = 0;
  }
  final echoed = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(echoed, output);
}

/// Changes playback speed of a PCM or IEEE float WAV file by resampling.
/// Speed values above 1 shorten duration and raise pitch; below 1 lengthen it.
Uint8List changeWavSpeed(Uint8List bytes, {double speed = 1.0}) {
  if (!speed.isFinite || speed < 0.25 || speed > 4) {
    throw ArgumentError('Speed must be between 0.25x and 4x.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Speed change supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if ((speed - 1).abs() < 1e-12) return Uint8List.fromList(bytes);
  final outputFrameCount = math.max(1, (parsed.frameCount / speed).round());
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final output = Uint8List(outputFrameCount * parsed.blockAlign);
  final outputView = ByteData.sublistView(output);
  for (var outputFrame = 0; outputFrame < outputFrameCount; outputFrame++) {
    final sourcePosition = outputFrame * speed;
    var firstFrame = sourcePosition.floor();
    if (firstFrame >= parsed.frameCount) firstFrame = parsed.frameCount - 1;
    final nextFrame = math.min(firstFrame + 1, parsed.frameCount - 1);
    final fraction = sourcePosition - firstFrame;
    final outputOffset = outputFrame * parsed.blockAlign;
    final firstOffset = firstFrame * parsed.blockAlign;
    final nextOffset = nextFrame * parsed.blockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final firstSample = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        firstOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      final nextSample = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        nextOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      final sample = firstSample + (nextSample - firstSample) * fraction;
      _writeNormalizedSample(
        output,
        outputView,
        outputOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
        sample,
      );
    }
  }
  final adjusted = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(adjusted, output);
}

enum WavTremoloWaveform { sine, triangle, square }

extension WavTremoloWaveformInfo on WavTremoloWaveform {
  String get label => switch (this) {
    WavTremoloWaveform.sine => 'Sine',
    WavTremoloWaveform.triangle => 'Triangle',
    WavTremoloWaveform.square => 'Square',
  };
}

double _tremoloWaveValue(WavTremoloWaveform waveform, double cycles) {
  final phase = 2 * math.pi * cycles;
  return switch (waveform) {
    WavTremoloWaveform.sine => math.sin(phase),
    WavTremoloWaveform.triangle => 2 / math.pi * math.asin(math.sin(phase)),
    WavTremoloWaveform.square => math.sin(phase) >= 0 ? 1.0 : -1.0,
  };
}

/// Applies amplitude-modulating tremolo to a PCM or IEEE float WAV file.
Uint8List applyWavTremolo(
  Uint8List bytes, {
  double rateHz = 5,
  double depth = 0.5,
  WavTremoloWaveform waveform = WavTremoloWaveform.sine,
}) {
  if (!rateHz.isFinite || rateHz <= 0 || rateHz > 50) {
    throw ArgumentError(
      'Tremolo rate must be greater than 0 and at most 50 Hz.',
    );
  }
  if (!depth.isFinite || depth < 0 || depth > 1) {
    throw ArgumentError('Tremolo depth must be between 0 and 1.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Tremolo supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (depth == 0) return Uint8List.fromList(bytes);
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final output = Uint8List(parsed.frameCount * parsed.blockAlign);
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final outputView = ByteData.sublistView(output);
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final seconds = frame / parsed.sampleRate;
    final lfo = _tremoloWaveValue(waveform, rateHz * seconds);
    final gain = 1 - depth * (0.5 + 0.5 * lfo);
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final sample = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      _writeNormalizedSample(
        output,
        outputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
        sample * gain,
      );
    }
  }
  final modulated = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(modulated, output);
}

/// Applies a peak-following noise gate to a PCM or IEEE float WAV file.
Uint8List applyWavNoiseGate(
  Uint8List bytes, {
  double thresholdDb = -40,
  double attackMs = 0,
  double releaseMs = 0,
}) {
  if (!thresholdDb.isFinite || thresholdDb < -120 || thresholdDb > 0) {
    throw ArgumentError(
      'Noise gate threshold must be between -120 dB and 0 dB.',
    );
  }
  if (!attackMs.isFinite || attackMs < 0 || attackMs > 1000) {
    throw ArgumentError('Noise gate attack must be between 0 and 1000 ms.');
  }
  if (!releaseMs.isFinite || releaseMs < 0 || releaseMs > 5000) {
    throw ArgumentError('Noise gate release must be between 0 and 5000 ms.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Noise gate supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  final threshold = math.pow(10, thresholdDb / 20).toDouble();
  final attackCoefficient = attackMs == 0
      ? 0.0
      : math.exp(-1 / (parsed.sampleRate * attackMs / 1000));
  final releaseCoefficient = releaseMs == 0
      ? 0.0
      : math.exp(-1 / (parsed.sampleRate * releaseMs / 1000));
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final output = Uint8List(parsed.frameCount * parsed.blockAlign);
  final outputView = ByteData.sublistView(output);
  final frameSamples = List<double>.filled(parsed.channels, 0);
  var gain = 0.0;
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    var peak = 0.0;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final sample = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      frameSamples[channel] = sample;
      if (sample.isFinite && sample.abs() > peak) peak = sample.abs();
    }
    final target = peak >= threshold ? 1.0 : 0.0;
    final coefficient = target > gain ? attackCoefficient : releaseCoefficient;
    gain = target + (gain - target) * coefficient;
    if (gain < 0) gain = 0;
    if (gain > 1) gain = 1;
    for (var channel = 0; channel < parsed.channels; channel++) {
      _writeNormalizedSample(
        output,
        outputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
        frameSamples[channel] * gain,
      );
    }
  }
  final gated = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(gated, output);
}

/// Applies dynamic-range compression to a PCM or IEEE float WAV file.
Uint8List applyWavCompressor(
  Uint8List bytes, {
  double thresholdDb = -20,
  double ratio = 3,
  double attackMs = 10,
  double releaseMs = 200,
  double makeupDb = 0,
}) {
  if (!thresholdDb.isFinite || thresholdDb < -60 || thresholdDb > 0) {
    throw ArgumentError(
      'Compressor threshold must be between -60 dB and 0 dB.',
    );
  }
  if (!ratio.isFinite || ratio < 1 || ratio > 20) {
    throw ArgumentError('Compression ratio must be between 1 and 20.');
  }
  if (!attackMs.isFinite || attackMs < 0 || attackMs > 200) {
    throw ArgumentError('Compressor attack must be between 0 and 200 ms.');
  }
  if (!releaseMs.isFinite || releaseMs < 0 || releaseMs > 2000) {
    throw ArgumentError('Compressor release must be between 0 and 2000 ms.');
  }
  if (!makeupDb.isFinite || makeupDb < -24 || makeupDb > 24) {
    throw ArgumentError('Makeup gain must be between -24 and 24 dB.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Compression supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if ((ratio - 1).abs() < 1e-12 && makeupDb == 0) {
    return Uint8List.fromList(bytes);
  }
  final thresholdAmplitude = math.pow(10, thresholdDb / 20).toDouble();
  final makeupGain = math.pow(10, makeupDb / 20).toDouble();
  final attackCoefficient = attackMs == 0
      ? 0.0
      : math.exp(-1 / (parsed.sampleRate * attackMs / 1000));
  final releaseCoefficient = releaseMs == 0
      ? 0.0
      : math.exp(-1 / (parsed.sampleRate * releaseMs / 1000));
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final output = Uint8List(parsed.frameCount * parsed.blockAlign);
  final outputView = ByteData.sublistView(output);
  final frameSamples = List<double>.filled(parsed.channels, 0);
  var envelope = 0.0;
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    var peak = 0.0;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final sample = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      frameSamples[channel] = sample;
      if (sample.isFinite && sample.abs() > peak) peak = sample.abs();
    }
    final coefficient = peak > envelope
        ? attackCoefficient
        : releaseCoefficient;
    envelope = peak + (envelope - peak) * coefficient;
    var gain = makeupGain;
    if (envelope > thresholdAmplitude && envelope > 0) {
      final compressed =
          thresholdAmplitude *
          math.pow(envelope / thresholdAmplitude, 1 / ratio);
      gain *= compressed / envelope;
    }
    for (var channel = 0; channel < parsed.channels; channel++) {
      _writeNormalizedSample(
        output,
        outputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
        frameSamples[channel] * gain,
      );
    }
  }
  final compressedWav = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(compressedWav, output);
}

enum WavNoiseColor { white, pink, brown }

extension WavNoiseColorLabel on WavNoiseColor {
  String get label => switch (this) {
    WavNoiseColor.white => 'White',
    WavNoiseColor.pink => 'Pink',
    WavNoiseColor.brown => 'Brown',
  };
}

/// Generates a deterministic PCM WAV file containing colored noise.
Uint8List generateNoiseWav({
  double durationSeconds = 1.0,
  int sampleRate = 44100,
  int channels = 2,
  int bitsPerSample = 16,
  WavNoiseColor color = WavNoiseColor.white,
  double amplitude = 0.5,
  int seed = 1,
}) {
  if (sampleRate <= 0 || sampleRate > 1000000) {
    throw ArgumentError('Sample rate must be between 1 and 1000000 Hz.');
  }
  if (!durationSeconds.isFinite ||
      durationSeconds <= 0 ||
      durationSeconds > 300) {
    throw ArgumentError('Duration must be between 0 and 300 seconds.');
  }
  if (channels != 1 && channels != 2) {
    throw ArgumentError('Channels must be 1 (mono) or 2 (stereo).');
  }
  if (bitsPerSample != 8 &&
      bitsPerSample != 16 &&
      bitsPerSample != 24 &&
      bitsPerSample != 32) {
    throw ArgumentError('Bit depth must be 8, 16, 24, or 32-bit PCM.');
  }
  if (!amplitude.isFinite || amplitude < 0 || amplitude > 1) {
    throw ArgumentError('Amplitude must be between 0 and 1.');
  }
  final frameCount = (durationSeconds * sampleRate).round();
  if (frameCount < 1) {
    throw ArgumentError(
      'Duration is too short to produce a sample at this sample rate.',
    );
  }
  final bytesPerSample = bitsPerSample ~/ 8;
  final blockAlign = channels * bytesPerSample;
  final data = Uint8List(frameCount * blockAlign);
  final view = ByteData.sublistView(data);
  final random = math.Random(seed);
  final b0 = List<double>.filled(channels, 0);
  final b1 = List<double>.filled(channels, 0);
  final b2 = List<double>.filled(channels, 0);
  final b3 = List<double>.filled(channels, 0);
  final b4 = List<double>.filled(channels, 0);
  final b5 = List<double>.filled(channels, 0);
  final b6 = List<double>.filled(channels, 0);
  final brownLast = List<double>.filled(channels, 0);
  for (var frame = 0; frame < frameCount; frame++) {
    final frameOffset = frame * blockAlign;
    for (var channel = 0; channel < channels; channel++) {
      final white = random.nextDouble() * 2 - 1;
      final double raw;
      switch (color) {
        case WavNoiseColor.white:
          raw = white;
        case WavNoiseColor.pink:
          b0[channel] = 0.99886 * b0[channel] + white * 0.0555179;
          b1[channel] = 0.99332 * b1[channel] + white * 0.0750759;
          b2[channel] = 0.96900 * b2[channel] + white * 0.1538520;
          b3[channel] = 0.86650 * b3[channel] + white * 0.3104856;
          b4[channel] = 0.55000 * b4[channel] + white * 0.5329522;
          b5[channel] = -0.7616 * b5[channel] - white * 0.0168980;
          raw =
              (b0[channel] +
                  b1[channel] +
                  b2[channel] +
                  b3[channel] +
                  b4[channel] +
                  b5[channel] +
                  b6[channel] +
                  white * 0.5362) *
              0.11;
          b6[channel] = white * 0.115926;
        case WavNoiseColor.brown:
          brownLast[channel] = (brownLast[channel] + 0.02 * white) / 1.02;
          raw = brownLast[channel] * 3.5;
      }
      final sample = raw.clamp(-1.0, 1.0) * amplitude;
      _writeNormalizedSample(
        data,
        view,
        frameOffset + channel * bytesPerSample,
        1,
        bitsPerSample,
        sample,
      );
    }
  }
  final fmtPayload = _buildPcmFmtPayload(
    1,
    channels,
    sampleRate,
    bitsPerSample,
  );
  final noise = _ParsedWav(
    audioFormat: 1,
    channels: channels,
    sampleRate: sampleRate,
    bitsPerSample: bitsPerSample,
    blockAlign: blockAlign,
    byteRate: sampleRate * blockAlign,
    fmtPayload: fmtPayload,
    dataBytes: data,
  );
  return _buildWav(noise, data);
}

/// Bitcrushes PCM or IEEE float WAV audio by reducing bit depth and sample rate.
Uint8List applyWavBitcrusher(
  Uint8List bytes, {
  int bits = 8,
  int sampleHold = 1,
  double mix = 1.0,
}) {
  if (bits < 1 || bits > 16) {
    throw ArgumentError('Bit depth must be between 1 and 16 bits.');
  }
  if (sampleHold < 1 || sampleHold > 64) {
    throw ArgumentError('Sample hold must be between 1 and 64 frames.');
  }
  if (!mix.isFinite || mix < 0 || mix > 1) {
    throw ArgumentError('Mix must be between 0 and 1.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Bitcrushing supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (mix == 0) return Uint8List.fromList(bytes);
  final steps = (1 << bits) - 1;
  double quantize(double sample) {
    final clamped = sample.clamp(-1.0, 1.0);
    final scaled = ((clamped + 1) * 0.5 * steps).round() / steps;
    return scaled * 2 - 1;
  }

  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final output = Uint8List(parsed.frameCount * parsed.blockAlign);
  final outputView = ByteData.sublistView(output);
  final held = List<double>.filled(parsed.channels, 0);
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    final shouldHold = frame % sampleHold == 0;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final sample = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      if (shouldHold) held[channel] = quantize(sample);
      final crushed = sample * (1 - mix) + held[channel] * mix;
      _writeNormalizedSample(
        output,
        outputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
        crushed,
      );
    }
  }
  final crushedWav = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(crushedWav, output);
}

/// Applies sine-carrier ring modulation to PCM or IEEE float WAV audio.
Uint8List applyWavRingModulator(
  Uint8List bytes, {
  double frequencyHz = 440,
  double mix = 1.0,
}) {
  if (!frequencyHz.isFinite || frequencyHz <= 0) {
    throw ArgumentError('Carrier frequency must be greater than 0 Hz.');
  }
  if (!mix.isFinite || mix < 0 || mix > 1) {
    throw ArgumentError('Mix must be between 0 and 1.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Ring modulation supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (frequencyHz >= parsed.sampleRate / 2) {
    throw ArgumentError(
      'Carrier frequency must be below half the sample rate.',
    );
  }
  if (mix == 0) return Uint8List.fromList(bytes);
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final output = Uint8List(parsed.frameCount * parsed.blockAlign);
  final outputView = ByteData.sublistView(output);
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    final seconds = frame / parsed.sampleRate;
    final carrier = math.sin(2 * math.pi * frequencyHz * seconds);
    final gain = (1 - mix) + mix * carrier;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final sample = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      _writeNormalizedSample(
        output,
        outputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
        sample * gain,
      );
    }
  }
  final modulatedWav = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(modulatedWav, output);
}

enum WavDistortionMode { softClip, hardClip }

extension WavDistortionModeLabel on WavDistortionMode {
  String get label => switch (this) {
    WavDistortionMode.softClip => 'Soft clip',
    WavDistortionMode.hardClip => 'Hard clip',
  };
}

/// Adds waveshaping distortion to PCM or IEEE float WAV audio.
Uint8List applyWavDistortion(
  Uint8List bytes, {
  double driveDb = 12,
  WavDistortionMode mode = WavDistortionMode.softClip,
  double mix = 1.0,
}) {
  if (!driveDb.isFinite || driveDb < 0 || driveDb > 48) {
    throw ArgumentError('Drive must be between 0 and 48 dB.');
  }
  if (!mix.isFinite || mix < 0 || mix > 1) {
    throw ArgumentError('Mix must be between 0 and 1.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Distortion supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (mix == 0) return Uint8List.fromList(bytes);
  final driveGain = math.pow(10, driveDb / 20).toDouble();
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final output = Uint8List(parsed.frameCount * parsed.blockAlign);
  final outputView = ByteData.sublistView(output);
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final sample = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      final driven = sample * driveGain;
      final wet = switch (mode) {
        WavDistortionMode.softClip => driven / (1 + driven.abs()),
        WavDistortionMode.hardClip => driven.clamp(-1.0, 1.0),
      };
      final distorted = sample * (1 - mix) + wet * mix;
      _writeNormalizedSample(
        output,
        outputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
        distorted,
      );
    }
  }
  final distortedWav = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(distortedWav, output);
}

/// Applies a modulated-delay chorus effect to PCM or IEEE float WAV audio.
Uint8List applyWavChorus(
  Uint8List bytes, {
  double rateHz = 0.8,
  double depthMs = 3.0,
  double delayMs = 15.0,
  double mix = 0.5,
}) {
  if (!rateHz.isFinite || rateHz <= 0 || rateHz > 20) {
    throw ArgumentError(
      'Chorus rate must be greater than 0 and at most 20 Hz.',
    );
  }
  if (!depthMs.isFinite || depthMs < 0 || depthMs > 20) {
    throw ArgumentError('Chorus depth must be between 0 and 20 ms.');
  }
  if (!delayMs.isFinite || delayMs < 0 || delayMs > 100) {
    throw ArgumentError('Chorus delay must be between 0 and 100 ms.');
  }
  if (!mix.isFinite || mix < 0 || mix > 1) {
    throw ArgumentError('Mix must be between 0 and 1.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Chorus supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (mix == 0) return Uint8List.fromList(bytes);
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final channels = <List<double>>[
    for (var channel = 0; channel < parsed.channels; channel++)
      List<double>.filled(parsed.frameCount, 0),
  ];
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      channels[channel][frame] = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
    }
  }
  double sampleAt(List<double> samples, double position) {
    if (position < 0) return 0;
    final index0 = position.floor();
    if (index0 >= samples.length) return 0;
    final fraction = position - index0;
    final sample0 = samples[index0];
    if (fraction == 0) return sample0;
    final sample1 = index0 + 1 < samples.length ? samples[index0 + 1] : 0.0;
    return sample0 + (sample1 - sample0) * fraction;
  }

  final output = Uint8List(parsed.frameCount * parsed.blockAlign);
  final outputView = ByteData.sublistView(output);
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    final seconds = frame / parsed.sampleRate;
    final lfo = math.sin(2 * math.pi * rateHz * seconds);
    final delaySeconds = delayMs / 1000 + depthMs / 1000 * lfo;
    final delaySamples = math.max(0.0, delaySeconds * parsed.sampleRate);
    final position = frame - delaySamples;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final dry = channels[channel][frame];
      final wet = sampleAt(channels[channel], position);
      final blended = dry * (1 - mix) + wet * mix;
      _writeNormalizedSample(
        output,
        outputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
        blended,
      );
    }
  }
  final chorusedWav = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(chorusedWav, output);
}

/// Widens or narrows the stereo image of a 2-channel WAV using mid/side gain.
Uint8List applyWavStereoWidener(Uint8List bytes, {double width = 1.5}) {
  if (!width.isFinite || width < 0 || width > 2) {
    throw ArgumentError('Stereo width must be between 0 and 2.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (parsed.channels != 2) {
    throw ArgumentError('Stereo widening requires a 2-channel WAV file.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Stereo widening supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (width == 1) return Uint8List.fromList(bytes);
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final output = Uint8List(parsed.frameCount * parsed.blockAlign);
  final outputView = ByteData.sublistView(output);
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    final left = _readNormalizedSample(
      parsed.dataBytes,
      inputView,
      frameOffset,
      parsed.audioFormat,
      parsed.bitsPerSample,
    );
    final right = _readNormalizedSample(
      parsed.dataBytes,
      inputView,
      frameOffset + bytesPerSample,
      parsed.audioFormat,
      parsed.bitsPerSample,
    );
    final mid = (left + right) / 2;
    final side = (left - right) / 2 * width;
    _writeNormalizedSample(
      output,
      outputView,
      frameOffset,
      parsed.audioFormat,
      parsed.bitsPerSample,
      mid + side,
    );
    _writeNormalizedSample(
      output,
      outputView,
      frameOffset + bytesPerSample,
      parsed.audioFormat,
      parsed.bitsPerSample,
      mid - side,
    );
  }
  final widenedWav = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(widenedWav, output);
}

/// Applies a peak limiter with instant attack and exponential gain release.
Uint8List applyWavLimiter(
  Uint8List bytes, {
  double ceilingDb = -1.0,
  double releaseMs = 50.0,
}) {
  if (!ceilingDb.isFinite || ceilingDb < -60 || ceilingDb > 0) {
    throw ArgumentError('Limiter ceiling must be between -60 and 0 dB.');
  }
  if (!releaseMs.isFinite || releaseMs < 0 || releaseMs > 2000) {
    throw ArgumentError('Limiter release must be between 0 and 2000 ms.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Limiter supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  final ceiling = math.pow(10, ceilingDb / 20).toDouble();
  final releaseCoefficient = releaseMs == 0
      ? 0.0
      : math.exp(-1 / (parsed.sampleRate * releaseMs / 1000));
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final output = Uint8List(parsed.frameCount * parsed.blockAlign);
  final outputView = ByteData.sublistView(output);
  final frameSamples = List<double>.filled(parsed.channels, 0);
  var currentGain = 1.0;
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    var peak = 0.0;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final sample = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      frameSamples[channel] = sample;
      final magnitude = sample.abs();
      if (magnitude.isFinite && magnitude > peak) peak = magnitude;
    }
    if (peak > ceiling && peak > 0) {
      final targetGain = ceiling / peak;
      if (targetGain < currentGain) {
        currentGain = targetGain;
      } else if (currentGain < 1) {
        currentGain =
            targetGain + (currentGain - targetGain) * releaseCoefficient;
      }
    } else if (currentGain < 1) {
      currentGain = 1 + (currentGain - 1) * releaseCoefficient;
    }
    for (var channel = 0; channel < parsed.channels; channel++) {
      _writeNormalizedSample(
        output,
        outputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
        frameSamples[channel] * currentGain,
      );
    }
  }
  final limitedWav = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(limitedWav, output);
}

/// Applies a feedback flanger effect to PCM or IEEE float WAV audio.
Uint8List applyWavFlanger(
  Uint8List bytes, {
  double rateHz = 0.5,
  double depthMs = 2.0,
  double delayMs = 3.0,
  double feedback = 0.5,
  double mix = 0.5,
}) {
  if (!rateHz.isFinite || rateHz <= 0 || rateHz > 20) {
    throw ArgumentError(
      'Flanger rate must be greater than 0 and at most 20 Hz.',
    );
  }
  if (!depthMs.isFinite || depthMs < 0 || depthMs > 20) {
    throw ArgumentError('Flanger depth must be between 0 and 20 ms.');
  }
  if (!delayMs.isFinite || delayMs < 0 || delayMs > 50) {
    throw ArgumentError('Flanger delay must be between 0 and 50 ms.');
  }
  if (!feedback.isFinite || feedback < -0.95 || feedback > 0.95) {
    throw ArgumentError('Flanger feedback must be between -0.95 and 0.95.');
  }
  if (!mix.isFinite || mix < 0 || mix > 1) {
    throw ArgumentError('Mix must be between 0 and 1.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Flanger supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (mix == 0) return Uint8List.fromList(bytes);
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final inputChannels = <List<double>>[
    for (var channel = 0; channel < parsed.channels; channel++)
      List<double>.filled(parsed.frameCount, 0),
  ];
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      inputChannels[channel][frame] = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
    }
  }
  double sampleAt(List<double> samples, double position) {
    if (position < 0) return 0;
    final index0 = position.floor();
    if (index0 >= samples.length) return 0;
    final fraction = position - index0;
    final sample0 = samples[index0];
    if (fraction == 0) return sample0;
    final sample1 = index0 + 1 < samples.length ? samples[index0 + 1] : 0.0;
    return sample0 + (sample1 - sample0) * fraction;
  }

  final lines = <List<double>>[
    for (var channel = 0; channel < parsed.channels; channel++)
      List<double>.filled(parsed.frameCount, 0),
  ];
  final output = Uint8List(parsed.frameCount * parsed.blockAlign);
  final outputView = ByteData.sublistView(output);
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    final seconds = frame / parsed.sampleRate;
    final lfo = math.sin(2 * math.pi * rateHz * seconds);
    final delaySeconds = delayMs / 1000 + depthMs / 1000 * lfo;
    final delaySamples = math.max(0.0, delaySeconds * parsed.sampleRate);
    final readPosition = frame - delaySamples;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final dry = inputChannels[channel][frame];
      final delayed = delaySamples <= 0
          ? dry
          : sampleAt(lines[channel], readPosition);
      lines[channel][frame] = dry + feedback * delayed;
      final blended = dry * (1 - mix) + delayed * mix;
      _writeNormalizedSample(
        output,
        outputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
        blended,
      );
    }
  }
  final flangedWav = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(flangedWav, output);
}

enum WavFilterMode { lowPass, highPass }

extension WavFilterModeLabel on WavFilterMode {
  String get label => switch (this) {
    WavFilterMode.lowPass => 'Low-pass',
    WavFilterMode.highPass => 'High-pass',
  };
}

/// Applies a one-pole low-pass or high-pass filter to PCM or float WAV audio.
Uint8List applyWavFilter(
  Uint8List bytes, {
  WavFilterMode mode = WavFilterMode.lowPass,
  double cutoffHz = 1000,
}) {
  if (!cutoffHz.isFinite || cutoffHz <= 0) {
    throw ArgumentError('Cutoff frequency must be greater than 0 Hz.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Filtering supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (cutoffHz >= parsed.sampleRate / 2) {
    throw ArgumentError('Cutoff frequency must be below half the sample rate.');
  }
  final rc = 1 / (2 * math.pi * cutoffHz);
  final dt = 1 / parsed.sampleRate;
  final alpha = dt / (rc + dt);
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final output = Uint8List(parsed.frameCount * parsed.blockAlign);
  final outputView = ByteData.sublistView(output);
  final lowPassState = List<double>.filled(parsed.channels, 0);
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final sample = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      final filtered =
          lowPassState[channel] + alpha * (sample - lowPassState[channel]);
      lowPassState[channel] = filtered;
      final outputSample = mode == WavFilterMode.lowPass
          ? filtered
          : sample - filtered;
      _writeNormalizedSample(
        output,
        outputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
        outputSample,
      );
    }
  }
  final filteredWav = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(filteredWav, output);
}

/// Applies a compact Schroeder-style reverb to PCM or IEEE float WAV audio.
Uint8List applyWavReverb(
  Uint8List bytes, {
  double roomSize = 0.7,
  double damping = 0.5,
  double mix = 0.25,
}) {
  if (!roomSize.isFinite || roomSize < 0 || roomSize > 0.95) {
    throw ArgumentError('Room size must be between 0 and 0.95.');
  }
  if (!damping.isFinite || damping < 0 || damping > 1) {
    throw ArgumentError('Damping must be between 0 and 1.');
  }
  if (!mix.isFinite || mix < 0 || mix > 1) {
    throw ArgumentError('Mix must be between 0 and 1.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Reverb supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (mix == 0) return Uint8List.fromList(bytes);
  const combDelays = [1116, 1188, 1277, 1356];
  const allpassDelays = [556, 441, 341, 225];
  final scale = parsed.sampleRate / 44100.0;
  int scaledDelay(int delay) => math.max(1, (delay * scale).round());
  final combLengths = [for (final delay in combDelays) scaledDelay(delay)];
  final allpassLengths = [
    for (final delay in allpassDelays) scaledDelay(delay),
  ];
  final combBuffers = <List<List<double>>>[
    for (var channel = 0; channel < parsed.channels; channel++)
      [for (final length in combLengths) List<double>.filled(length, 0)],
  ];
  final allpassBuffers = <List<List<double>>>[
    for (var channel = 0; channel < parsed.channels; channel++)
      [for (final length in allpassLengths) List<double>.filled(length, 0)],
  ];
  final combIndexes = [
    for (var channel = 0; channel < parsed.channels; channel++)
      List<int>.filled(combDelays.length, 0),
  ];
  final combFilterStores = [
    for (var channel = 0; channel < parsed.channels; channel++)
      List<double>.filled(combDelays.length, 0),
  ];
  final allpassIndexes = [
    for (var channel = 0; channel < parsed.channels; channel++)
      List<int>.filled(allpassDelays.length, 0),
  ];
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final output = Uint8List(parsed.frameCount * parsed.blockAlign);
  final outputView = ByteData.sublistView(output);
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final input = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      var wet = 0.0;
      for (var c = 0; c < combDelays.length; c++) {
        final buffer = combBuffers[channel][c];
        final index = combIndexes[channel][c];
        final delayed = buffer[index];
        final filterStore =
            delayed * (1 - damping) + combFilterStores[channel][c] * damping;
        combFilterStores[channel][c] = filterStore;
        buffer[index] = input + filterStore * roomSize;
        combIndexes[channel][c] = (index + 1) % buffer.length;
        wet += delayed;
      }
      wet *= 0.25;
      for (var a = 0; a < allpassDelays.length; a++) {
        final buffer = allpassBuffers[channel][a];
        final index = allpassIndexes[channel][a];
        final buffered = buffer[index];
        final stageOutput = -wet + buffered;
        buffer[index] = wet + buffered * 0.5;
        allpassIndexes[channel][a] = (index + 1) % buffer.length;
        wet = stageOutput;
      }
      final blended = input * (1 - mix) + wet * mix;
      _writeNormalizedSample(
        output,
        outputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
        blended,
      );
    }
  }
  final reverberatedWav = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(reverberatedWav, output);
}

/// Removes or isolates the stereo center channel (karaoke processing).
Uint8List applyWavVocalRemover(
  Uint8List bytes, {
  String mode = 'remove',
  double strength = 1.0,
}) {
  if (mode != 'remove' && mode != 'isolate') {
    throw ArgumentError("Mode must be 'remove' or 'isolate'.");
  }
  if (!strength.isFinite || strength < 0 || strength > 1) {
    throw ArgumentError('Strength must be between 0 and 1.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Vocal remover supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (parsed.channels != 2) {
    throw ArgumentError('Vocal remover requires a stereo WAV file.');
  }
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final output = Uint8List(parsed.frameCount * parsed.blockAlign);
  final outputView = ByteData.sublistView(output);
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    final left = _readNormalizedSample(
      parsed.dataBytes,
      inputView,
      frameOffset,
      parsed.audioFormat,
      parsed.bitsPerSample,
    );
    final right = _readNormalizedSample(
      parsed.dataBytes,
      inputView,
      frameOffset + bytesPerSample,
      parsed.audioFormat,
      parsed.bitsPerSample,
    );
    final mid = (left + right) * 0.5;
    final side = (left - right) * 0.5;
    final mixed = mode == 'remove'
        ? mid * (1 - strength) + side * strength
        : side * (1 - strength) + mid * strength;
    _writeNormalizedSample(
      output,
      outputView,
      frameOffset,
      parsed.audioFormat,
      parsed.bitsPerSample,
      mixed,
    );
    _writeNormalizedSample(
      output,
      outputView,
      frameOffset + bytesPerSample,
      parsed.audioFormat,
      parsed.bitsPerSample,
      mixed,
    );
  }
  final processedWav = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(processedWav, output);
}

/// Applies a four-stage modulated allpass phaser effect to WAV audio.
Uint8List applyWavPhaser(
  Uint8List bytes, {
  double rateHz = 0.5,
  double depth = 0.8,
  double mix = 0.5,
  double feedback = 0.4,
}) {
  if (!rateHz.isFinite || rateHz < 0.05 || rateHz > 10) {
    throw ArgumentError('Phaser rate must be between 0.05 and 10 Hz.');
  }
  if (!depth.isFinite || depth < 0 || depth > 1) {
    throw ArgumentError('Phaser depth must be between 0 and 1.');
  }
  if (!mix.isFinite || mix < 0 || mix > 1) {
    throw ArgumentError('Phaser mix must be between 0 and 1.');
  }
  if (!feedback.isFinite || feedback < 0 || feedback > 0.9) {
    throw ArgumentError('Phaser feedback must be between 0 and 0.9.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Phaser supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (mix == 0) return Uint8List.fromList(bytes);
  const stageCount = 4;
  final previousInputs = [
    for (var channel = 0; channel < parsed.channels; channel++)
      List<double>.filled(stageCount, 0),
  ];
  final previousOutputs = [
    for (var channel = 0; channel < parsed.channels; channel++)
      List<double>.filled(stageCount, 0),
  ];
  final feedbackState = List<double>.filled(parsed.channels, 0);
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final output = Uint8List(parsed.frameCount * parsed.blockAlign);
  final outputView = ByteData.sublistView(output);
  final phaseStep = rateHz / parsed.sampleRate;
  var lfoPhase = 0.0;
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final lfo = 0.5 - 0.5 * math.cos(2 * math.pi * lfoPhase);
    var frequency = 1000.0 * math.pow(2.5, (lfo - 0.5) * 2 * depth).toDouble();
    final maxFrequency = parsed.sampleRate * 0.45;
    if (frequency > maxFrequency) frequency = maxFrequency;
    if (frequency < 1) frequency = 1;
    final tangent = math.tan(math.pi * frequency / parsed.sampleRate);
    final coefficient = (1 - tangent) / (1 + tangent);
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final offset = frameOffset + channel * bytesPerSample;
      final input = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        offset,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      var stageInput = input + feedbackState[channel] * feedback;
      for (var stage = 0; stage < stageCount; stage++) {
        final stageOutput =
            coefficient * stageInput +
            previousInputs[channel][stage] -
            coefficient * previousOutputs[channel][stage];
        previousInputs[channel][stage] = stageInput;
        previousOutputs[channel][stage] = stageOutput;
        stageInput = stageOutput;
      }
      final wet = stageInput;
      feedbackState[channel] = wet;
      final blended = input * (1 - mix) + wet * mix;
      _writeNormalizedSample(
        output,
        outputView,
        offset,
        parsed.audioFormat,
        parsed.bitsPerSample,
        blended,
      );
    }
    lfoPhase = (lfoPhase + phaseStep) % 1.0;
  }
  final processedWav = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(processedWav, output);
}

/// Applies a modulated delay-line vibrato effect to WAV audio.
Uint8List applyWavVibrato(
  Uint8List bytes, {
  double rateHz = 5.0,
  double depthMs = 3.0,
  double mix = 0.7,
}) {
  if (!rateHz.isFinite || rateHz < 0.1 || rateHz > 12) {
    throw ArgumentError('Vibrato rate must be between 0.1 and 12 Hz.');
  }
  if (!depthMs.isFinite || depthMs < 0 || depthMs > 20) {
    throw ArgumentError('Vibrato depth must be between 0 and 20 milliseconds.');
  }
  if (!mix.isFinite || mix < 0 || mix > 1) {
    throw ArgumentError('Vibrato mix must be between 0 and 1.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Vibrato supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (mix == 0 || depthMs == 0) return Uint8List.fromList(bytes);
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final output = Uint8List(parsed.frameCount * parsed.blockAlign);
  final outputView = ByteData.sublistView(output);
  final baseDelayMs = depthMs + 1.0;
  final maxDelayMs = baseDelayMs + depthMs;
  var maxDelaySamples = (maxDelayMs * parsed.sampleRate / 1000).ceil() + 4;
  if (maxDelaySamples < 4) maxDelaySamples = 4;
  final bufferLength = maxDelaySamples + 2;
  final buffers = [
    for (var channel = 0; channel < parsed.channels; channel++)
      List<double>.filled(bufferLength, 0),
  ];
  var writeIndex = 0;
  final phaseStep = rateHz / parsed.sampleRate;
  var lfoPhase = 0.0;
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final lfo = math.sin(2 * math.pi * lfoPhase);
    final delayMs = baseDelayMs + depthMs * lfo;
    var delaySamples = delayMs * parsed.sampleRate / 1000.0;
    if (delaySamples < 1) delaySamples = 1;
    if (delaySamples > bufferLength - 2) {
      delaySamples = (bufferLength - 2).toDouble();
    }
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final offset = frameOffset + channel * bytesPerSample;
      final input = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        offset,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      final buffer = buffers[channel];
      buffer[writeIndex] = input;
      final readPosition = writeIndex - delaySamples;
      final whole = readPosition.floor();
      final fraction = readPosition - whole;
      var index0 = whole % bufferLength;
      if (index0 < 0) index0 += bufferLength;
      final index1 = (index0 + 1) % bufferLength;
      final delayed =
          buffer[index0] * (1 - fraction) + buffer[index1] * fraction;
      final blended = input * (1 - mix) + delayed * mix;
      _writeNormalizedSample(
        output,
        outputView,
        offset,
        parsed.audioFormat,
        parsed.bitsPerSample,
        blended,
      );
    }
    writeIndex = (writeIndex + 1) % bufferLength;
    lfoPhase = (lfoPhase + phaseStep) % 1.0;
  }
  final processedWav = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(processedWav, output);
}

/// Applies stereo auto-panning with a sinusoidal LFO to WAV audio.
Uint8List applyWavAutoPan(
  Uint8List bytes, {
  double rateHz = 0.5,
  double depth = 0.8,
  double mix = 1.0,
}) {
  if (!rateHz.isFinite || rateHz < 0.05 || rateHz > 10) {
    throw ArgumentError('Auto pan rate must be between 0.05 and 10 Hz.');
  }
  if (!depth.isFinite || depth < 0 || depth > 1) {
    throw ArgumentError('Auto pan depth must be between 0 and 1.');
  }
  if (!mix.isFinite || mix < 0 || mix > 1) {
    throw ArgumentError('Auto pan mix must be between 0 and 1.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Auto pan supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (parsed.channels != 2) {
    throw ArgumentError('Auto pan requires a stereo WAV file.');
  }
  if (mix == 0 || depth == 0) return Uint8List.fromList(bytes);
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final output = Uint8List(parsed.frameCount * parsed.blockAlign);
  final outputView = ByteData.sublistView(output);
  final phaseStep = rateHz / parsed.sampleRate;
  var phase = 0.0;
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    final leftOffset = frameOffset;
    final rightOffset = frameOffset + bytesPerSample;
    final left = _readNormalizedSample(
      parsed.dataBytes,
      inputView,
      leftOffset,
      parsed.audioFormat,
      parsed.bitsPerSample,
    );
    final right = _readNormalizedSample(
      parsed.dataBytes,
      inputView,
      rightOffset,
      parsed.audioFormat,
      parsed.bitsPerSample,
    );
    final mono = (left + right) * 0.5;
    final pan = depth * math.sin(2 * math.pi * phase);
    final angle = (pan + 1) * math.pi / 4;
    final wetLeft = mono * math.cos(angle);
    final wetRight = mono * math.sin(angle);
    final blendedLeft = left * (1 - mix) + wetLeft * mix;
    final blendedRight = right * (1 - mix) + wetRight * mix;
    _writeNormalizedSample(
      output,
      outputView,
      leftOffset,
      parsed.audioFormat,
      parsed.bitsPerSample,
      blendedLeft,
    );
    _writeNormalizedSample(
      output,
      outputView,
      rightOffset,
      parsed.audioFormat,
      parsed.bitsPerSample,
      blendedRight,
    );
    phase = (phase + phaseStep) % 1.0;
  }
  final processedWav = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(processedWav, output);
}

/// Applies a straightforward three-band low/mid/high EQ to WAV audio.
Uint8List applyWavEq(
  Uint8List bytes, {
  double lowDb = 0,
  double midDb = 0,
  double highDb = 0,
}) {
  for (final gain in [lowDb, midDb, highDb]) {
    if (!gain.isFinite || gain < -24 || gain > 24) {
      throw ArgumentError('EQ gains must be between -24 and 24 dB.');
    }
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Equalizer supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (lowDb == 0 && midDb == 0 && highDb == 0) {
    return Uint8List.fromList(bytes);
  }
  final lowGain = math.pow(10, lowDb / 20).toDouble();
  final midGain = math.pow(10, midDb / 20).toDouble();
  final highGain = math.pow(10, highDb / 20).toDouble();
  final lowCutoff = 250.0;
  final highCutoff = 4000.0;
  final lowAlpha = 1 - math.exp(-2 * math.pi * lowCutoff / parsed.sampleRate);
  final highAlpha = 1 - math.exp(-2 * math.pi * highCutoff / parsed.sampleRate);
  final lowStates = List<double>.filled(parsed.channels, 0);
  final highStates = List<double>.filled(parsed.channels, 0);
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final output = Uint8List(parsed.frameCount * parsed.blockAlign);
  final outputView = ByteData.sublistView(output);
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final offset = frameOffset + channel * bytesPerSample;
      final input = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        offset,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      lowStates[channel] += lowAlpha * (input - lowStates[channel]);
      highStates[channel] += highAlpha * (input - highStates[channel]);
      final low = lowStates[channel];
      final mid = highStates[channel] - lowStates[channel];
      final high = input - highStates[channel];
      final outputSample = low * lowGain + mid * midGain + high * highGain;
      _writeNormalizedSample(
        output,
        outputView,
        offset,
        parsed.audioFormat,
        parsed.bitsPerSample,
        outputSample,
      );
    }
  }
  final processedWav = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(processedWav, output);
}

/// Applies a stereo ping-pong feedback delay to WAV audio.
Uint8List applyWavPingPongDelay(
  Uint8List bytes, {
  double delayMs = 300,
  double feedback = 0.4,
  double mix = 0.35,
}) {
  if (!delayMs.isFinite || delayMs < 1 || delayMs > 2000) {
    throw ArgumentError('Delay must be between 1 and 2000 milliseconds.');
  }
  if (!feedback.isFinite || feedback < 0 || feedback > 0.9) {
    throw ArgumentError('Feedback must be between 0 and 0.9.');
  }
  if (!mix.isFinite || mix < 0 || mix > 1) {
    throw ArgumentError('Mix must be between 0 and 1.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Ping-pong delay supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (parsed.channels != 2) {
    throw ArgumentError('Ping-pong delay requires a stereo WAV file.');
  }
  if (mix == 0) return Uint8List.fromList(bytes);
  final delaySamples = math.max(
    1,
    (delayMs * parsed.sampleRate / 1000).round(),
  );
  final bufferLeft = List<double>.filled(delaySamples, 0);
  final bufferRight = List<double>.filled(delaySamples, 0);
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final output = Uint8List(parsed.frameCount * parsed.blockAlign);
  final outputView = ByteData.sublistView(output);
  var writeIndex = 0;
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    final leftOffset = frameOffset;
    final rightOffset = frameOffset + bytesPerSample;
    final left = _readNormalizedSample(
      parsed.dataBytes,
      inputView,
      leftOffset,
      parsed.audioFormat,
      parsed.bitsPerSample,
    );
    final right = _readNormalizedSample(
      parsed.dataBytes,
      inputView,
      rightOffset,
      parsed.audioFormat,
      parsed.bitsPerSample,
    );
    final tapLeft = bufferLeft[writeIndex];
    final tapRight = bufferRight[writeIndex];
    final mono = (left + right) * 0.5;
    bufferLeft[writeIndex] = mono + tapRight * feedback;
    bufferRight[writeIndex] = tapLeft * feedback;
    final outLeft = left + tapLeft * mix;
    final outRight = right + tapRight * mix;
    _writeNormalizedSample(
      output,
      outputView,
      leftOffset,
      parsed.audioFormat,
      parsed.bitsPerSample,
      outLeft,
    );
    _writeNormalizedSample(
      output,
      outputView,
      rightOffset,
      parsed.audioFormat,
      parsed.bitsPerSample,
      outRight,
    );
    writeIndex++;
    if (writeIndex >= delaySamples) writeIndex = 0;
  }
  final processedWav = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(processedWav, output);
}

/// Inverts the polarity of the left and/or right channels of mono or stereo WAV audio.
Uint8List applyWavPhaseInvert(
  Uint8List bytes, {
  bool invertLeft = true,
  bool invertRight = true,
}) {
  if (!invertLeft && !invertRight) {
    throw ArgumentError('Select at least one channel to invert.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Phase inversion supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (parsed.channels > 2) {
    throw ArgumentError('Phase inverter supports mono or stereo WAV files.');
  }
  final mono = parsed.channels == 1;
  final flipLeft = mono ? (invertLeft || invertRight) : invertLeft;
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final output = Uint8List(parsed.frameCount * parsed.blockAlign);
  final outputView = ByteData.sublistView(output);
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final offset = frameOffset + channel * bytesPerSample;
      final input = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        offset,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      final flip = channel == 0 ? flipLeft : invertRight;
      _writeNormalizedSample(
        output,
        outputView,
        offset,
        parsed.audioFormat,
        parsed.bitsPerSample,
        flip ? -input : input,
      );
    }
  }
  final processedWav = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(processedWav, output);
}

/// Applies a static stereo balance to WAV audio, attenuating the opposite channel.
Uint8List applyWavBalance(Uint8List bytes, {double balance = 0}) {
  if (!balance.isFinite || balance < -1 || balance > 1) {
    throw ArgumentError('Balance must be between -1 and 1.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Stereo balance supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (parsed.channels != 2) {
    throw ArgumentError('Stereo balance requires a stereo WAV file.');
  }
  if (balance == 0) return Uint8List.fromList(bytes);
  final leftGain = balance > 0 ? 1 - balance : 1.0;
  final rightGain = balance < 0 ? 1 + balance : 1.0;
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final output = Uint8List(parsed.frameCount * parsed.blockAlign);
  final outputView = ByteData.sublistView(output);
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    final leftOffset = frameOffset;
    final rightOffset = frameOffset + bytesPerSample;
    final left = _readNormalizedSample(
      parsed.dataBytes,
      inputView,
      leftOffset,
      parsed.audioFormat,
      parsed.bitsPerSample,
    );
    final right = _readNormalizedSample(
      parsed.dataBytes,
      inputView,
      rightOffset,
      parsed.audioFormat,
      parsed.bitsPerSample,
    );
    _writeNormalizedSample(
      output,
      outputView,
      leftOffset,
      parsed.audioFormat,
      parsed.bitsPerSample,
      left * leftGain,
    );
    _writeNormalizedSample(
      output,
      outputView,
      rightOffset,
      parsed.audioFormat,
      parsed.bitsPerSample,
      right * rightGain,
    );
  }
  final processedWav = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(processedWav, output);
}

/// Generates a PCM WAV file containing a linear or logarithmic frequency sweep.
Uint8List generateSweepWav({
  double startFrequency = 20,
  double endFrequency = 20000,
  double durationSeconds = 1.0,
  int sampleRate = 44100,
  int channels = 1,
  int bitsPerSample = 16,
  double amplitude = 0.5,
  bool logarithmic = true,
}) {
  if (!startFrequency.isFinite || startFrequency <= 0) {
    throw ArgumentError('Start frequency must be greater than 0 Hz.');
  }
  if (!endFrequency.isFinite || endFrequency <= 0) {
    throw ArgumentError('End frequency must be greater than 0 Hz.');
  }
  if (sampleRate <= 0 || sampleRate > 1000000) {
    throw ArgumentError('Sample rate must be between 1 and 1000000 Hz.');
  }
  if (startFrequency >= sampleRate / 2 || endFrequency >= sampleRate / 2) {
    throw ArgumentError('Frequencies must be below half the sample rate.');
  }
  if (!durationSeconds.isFinite ||
      durationSeconds <= 0 ||
      durationSeconds > 300) {
    throw ArgumentError('Duration must be between 0 and 300 seconds.');
  }
  if (channels != 1 && channels != 2) {
    throw ArgumentError('Channels must be 1 (mono) or 2 (stereo).');
  }
  if (bitsPerSample != 8 &&
      bitsPerSample != 16 &&
      bitsPerSample != 24 &&
      bitsPerSample != 32) {
    throw ArgumentError('Bit depth must be 8, 16, 24, or 32-bit PCM.');
  }
  if (!amplitude.isFinite || amplitude < 0 || amplitude > 1) {
    throw ArgumentError('Amplitude must be between 0 and 1.');
  }
  final frameCount = (durationSeconds * sampleRate).round();
  if (frameCount < 1) {
    throw ArgumentError(
      'Duration is too short to produce a sample at this sample rate.',
    );
  }
  final sweepRange = endFrequency - startFrequency;
  final useExponential = logarithmic && sweepRange.abs() > 1e-9;
  final logRatio = useExponential ? endFrequency / startFrequency : 1.0;
  final logScale = useExponential
      ? startFrequency * durationSeconds / math.log(logRatio)
      : 0.0;
  final bytesPerSample = bitsPerSample ~/ 8;
  final blockAlign = channels * bytesPerSample;
  final data = Uint8List(frameCount * blockAlign);
  final view = ByteData.sublistView(data);
  for (var frame = 0; frame < frameCount; frame++) {
    final t = frame / sampleRate;
    final double cycles;
    if (useExponential) {
      cycles = logScale * (math.pow(logRatio, t / durationSeconds) - 1);
    } else if (sweepRange.abs() > 1e-9) {
      cycles = startFrequency * t + sweepRange * t * t / (2 * durationSeconds);
    } else {
      cycles = startFrequency * t;
    }
    final sample = amplitude * math.sin(2 * math.pi * cycles);
    final frameOffset = frame * blockAlign;
    for (var channel = 0; channel < channels; channel++) {
      _writeNormalizedSample(
        data,
        view,
        frameOffset + channel * bytesPerSample,
        1,
        bitsPerSample,
        sample,
      );
    }
  }
  final fmtPayload = _buildPcmFmtPayload(
    1,
    channels,
    sampleRate,
    bitsPerSample,
  );
  final sweep = _ParsedWav(
    audioFormat: 1,
    channels: channels,
    sampleRate: sampleRate,
    bitsPerSample: bitsPerSample,
    blockAlign: blockAlign,
    byteRate: sampleRate * blockAlign,
    fmtPayload: fmtPayload,
    dataBytes: data,
  );
  return _buildWav(sweep, data);
}

/// Applies a reverse reverb effect so the reverberated tail precedes transients.
Uint8List applyWavReverseReverb(
  Uint8List bytes, {
  double roomSize = 0.75,
  double damping = 0.4,
  double mix = 0.35,
}) {
  if (!roomSize.isFinite || roomSize < 0 || roomSize > 0.95) {
    throw ArgumentError('Room size must be between 0 and 0.95.');
  }
  if (!damping.isFinite || damping < 0 || damping > 1) {
    throw ArgumentError('Damping must be between 0 and 1.');
  }
  if (!mix.isFinite || mix < 0 || mix > 1) {
    throw ArgumentError('Mix must be between 0 and 1.');
  }
  final reversed = reverseWav(bytes);
  final reverberated = applyWavReverb(
    reversed,
    roomSize: roomSize,
    damping: damping,
    mix: mix,
  );
  return reverseWav(reverberated);
}

/// Stereo correlation and mid/side level statistics for a WAV recording.
class WavStereoStats {
  const WavStereoStats({
    required this.correlation,
    required this.leftRms,
    required this.rightRms,
    required this.midRms,
    required this.sideRms,
    required this.frameCount,
    required this.sampleRate,
  });

  final double correlation;
  final double leftRms;
  final double rightRms;
  final double midRms;
  final double sideRms;
  final int frameCount;
  final int sampleRate;

  double get stereoWidth => midRms == 0 ? 0 : sideRms / midRms;

  String get phaseLabel {
    if (leftRms == 0 && rightRms == 0) return 'Silent';
    if (correlation > 0.5) return 'In phase';
    if (correlation < -0.2) return 'Out of phase';
    return 'Wide / uncorrelated';
  }
}

/// Analyzes stereo correlation, phase relationship, and mid/side RMS levels.
WavStereoStats analyzeWavStereo(Uint8List bytes) {
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Stereo analysis supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (parsed.channels != 2) {
    throw ArgumentError('Stereo analysis requires a stereo WAV file.');
  }
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  var sumLeftSquared = 0.0;
  var sumRightSquared = 0.0;
  var sumLeftRight = 0.0;
  var sumMidSquared = 0.0;
  var sumSideSquared = 0.0;
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    final left = _readNormalizedSample(
      parsed.dataBytes,
      inputView,
      frameOffset,
      parsed.audioFormat,
      parsed.bitsPerSample,
    );
    final right = _readNormalizedSample(
      parsed.dataBytes,
      inputView,
      frameOffset + bytesPerSample,
      parsed.audioFormat,
      parsed.bitsPerSample,
    );
    final mid = (left + right) * 0.5;
    final side = (left - right) * 0.5;
    sumLeftSquared += left * left;
    sumRightSquared += right * right;
    sumLeftRight += left * right;
    sumMidSquared += mid * mid;
    sumSideSquared += side * side;
  }
  final frames = parsed.frameCount.toDouble();
  final denominator = math.sqrt(sumLeftSquared * sumRightSquared);
  final correlation = (sumLeftSquared == 0 || sumRightSquared == 0)
      ? 0.0
      : (sumLeftRight / denominator).clamp(-1.0, 1.0).toDouble();
  return WavStereoStats(
    correlation: correlation,
    leftRms: math.sqrt(sumLeftSquared / frames),
    rightRms: math.sqrt(sumRightSquared / frames),
    midRms: math.sqrt(sumMidSquared / frames),
    sideRms: math.sqrt(sumSideSquared / frames),
    frameCount: parsed.frameCount,
    sampleRate: parsed.sampleRate,
  );
}

/// Applies triangular PDF dither while converting WAV audio to PCM bit depth.
Uint8List applyWavDither(
  Uint8List bytes, {
  int targetBits = 16,
  double amount = 1.0,
  math.Random? random,
}) {
  if (targetBits != 8 &&
      targetBits != 16 &&
      targetBits != 24 &&
      targetBits != 32) {
    throw ArgumentError('Target bit depth must be 8, 16, 24, or 32-bit PCM.');
  }
  if (!amount.isFinite || amount < 0 || amount > 2) {
    throw ArgumentError('Dither amount must be between 0 and 2.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Dithering supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  final sourceBytesPerSample = parsed.bitsPerSample ~/ 8;
  final targetBytesPerSample = targetBits ~/ 8;
  final targetBlockAlign = parsed.channels * targetBytesPerSample;
  final output = Uint8List(parsed.frameCount * targetBlockAlign);
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final outputView = ByteData.sublistView(output);
  final rng = random ?? math.Random.secure();
  final lsb = 1.0 / (1 << (targetBits - 1));
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final inputFrameOffset = frame * parsed.blockAlign;
    final outputFrameOffset = frame * targetBlockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final sample = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        inputFrameOffset + channel * sourceBytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      final noise = amount == 0
          ? 0.0
          : (rng.nextDouble() - rng.nextDouble()) * lsb * amount;
      _writeNormalizedSample(
        output,
        outputView,
        outputFrameOffset + channel * targetBytesPerSample,
        1,
        targetBits,
        sample + noise,
      );
    }
  }
  final dithered = _ParsedWav(
    audioFormat: 1,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: targetBits,
    blockAlign: targetBlockAlign,
    byteRate: parsed.sampleRate * targetBlockAlign,
    fmtPayload: _buildPcmFmtPayload(
      1,
      parsed.channels,
      parsed.sampleRate,
      targetBits,
    ),
    dataBytes: output,
  );
  return _buildWav(dithered, output);
}

class WavSpectrumStats {
  const WavSpectrumStats({
    required this.dominantFrequencyHz,
    required this.spectralCentroidHz,
    required this.lowEnergyRatio,
    required this.midEnergyRatio,
    required this.highEnergyRatio,
    required this.rms,
    required this.sampleRate,
    required this.frameCount,
    required this.fftSize,
    required this.spectrum,
  });

  final double dominantFrequencyHz;
  final double spectralCentroidHz;
  final double lowEnergyRatio;
  final double midEnergyRatio;
  final double highEnergyRatio;
  final double rms;
  final int sampleRate;
  final int frameCount;
  final int fftSize;
  final List<double> spectrum;
}

void _fftInPlace(List<double> real, List<double> imag) {
  final n = real.length;
  var j = 0;
  for (var i = 1; i < n; i++) {
    var bit = n >> 1;
    while ((j & bit) != 0) {
      j ^= bit;
      bit >>= 1;
    }
    j ^= bit;
    if (i < j) {
      final tempReal = real[i];
      real[i] = real[j];
      real[j] = tempReal;
      final tempImag = imag[i];
      imag[i] = imag[j];
      imag[j] = tempImag;
    }
  }
  for (var length = 2; length <= n; length <<= 1) {
    final angle = -2 * math.pi / length;
    final wLengthReal = math.cos(angle);
    final wLengthImag = math.sin(angle);
    final halfLength = length >> 1;
    for (var start = 0; start < n; start += length) {
      var wReal = 1.0;
      var wImag = 0.0;
      for (var offset = 0; offset < halfLength; offset++) {
        final even = start + offset;
        final odd = even + halfLength;
        final vReal = real[odd] * wReal - imag[odd] * wImag;
        final vImag = real[odd] * wImag + imag[odd] * wReal;
        final uReal = real[even];
        final uImag = imag[even];
        real[even] = uReal + vReal;
        imag[even] = uImag + vImag;
        real[odd] = uReal - vReal;
        imag[odd] = uImag - vImag;
        final nextWReal = wReal * wLengthReal - wImag * wLengthImag;
        wImag = wReal * wLengthImag + wImag * wLengthReal;
        wReal = nextWReal;
      }
    }
  }
}

/// Analyzes WAV frequency content using a Hann-windowed radix-2 FFT.
WavSpectrumStats analyzeWavSpectrum(Uint8List bytes, {int maxFftSize = 4096}) {
  if (maxFftSize < 64 ||
      maxFftSize > 65536 ||
      (maxFftSize & (maxFftSize - 1)) != 0) {
    throw ArgumentError(
      'FFT size must be a power of two between 64 and 65536 samples.',
    );
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Spectrum analysis supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  var fftSize = 64;
  while (fftSize * 2 <= maxFftSize && fftSize * 2 <= parsed.frameCount) {
    fftSize *= 2;
  }
  final half = fftSize ~/ 2;
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final view = ByteData.sublistView(parsed.dataBytes);
  var sumSquares = 0.0;
  var sampleCount = 0;
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final sample = _readNormalizedSample(
        parsed.dataBytes,
        view,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      sumSquares += sample * sample;
      sampleCount++;
    }
  }
  final rms = sampleCount == 0 ? 0.0 : math.sqrt(sumSquares / sampleCount);
  final frameStarts = <int>[];
  if (parsed.frameCount <= fftSize) {
    frameStarts.add(0);
  } else {
    const analysisFrames = 4;
    final maxStart = parsed.frameCount - fftSize;
    for (var index = 0; index < analysisFrames; index++) {
      frameStarts.add((maxStart * index / (analysisFrames - 1)).round());
    }
  }
  final window = List<double>.generate(
    fftSize,
    (index) => fftSize == 1
        ? 1.0
        : 0.5 * (1 - math.cos(2 * math.pi * index / (fftSize - 1))),
  );
  final accumulatedPower = List<double>.filled(half + 1, 0);
  for (final start in frameStarts) {
    final real = List<double>.filled(fftSize, 0);
    final imag = List<double>.filled(fftSize, 0);
    for (var index = 0; index < fftSize; index++) {
      final frameIndex = start + index;
      if (frameIndex >= parsed.frameCount) break;
      final frameOffset = frameIndex * parsed.blockAlign;
      var sample = 0.0;
      for (var channel = 0; channel < parsed.channels; channel++) {
        sample += _readNormalizedSample(
          parsed.dataBytes,
          view,
          frameOffset + channel * bytesPerSample,
          parsed.audioFormat,
          parsed.bitsPerSample,
        );
      }
      real[index] = (sample / parsed.channels) * window[index];
    }
    _fftInPlace(real, imag);
    for (var bin = 1; bin <= half; bin++) {
      accumulatedPower[bin] += real[bin] * real[bin] + imag[bin] * imag[bin];
    }
  }
  final magnitudes = List<double>.filled(half + 1, 0);
  var peakBin = 1;
  var peakMagnitude = 0.0;
  for (var bin = 1; bin <= half; bin++) {
    final magnitude = math.sqrt(accumulatedPower[bin]);
    magnitudes[bin] = magnitude;
    if (magnitude > peakMagnitude) {
      peakMagnitude = magnitude;
      peakBin = bin;
    }
  }
  const spectrumLength = 48;
  final spectrum = List<double>.filled(spectrumLength, 0);
  if (peakMagnitude <= 1e-12) {
    return WavSpectrumStats(
      dominantFrequencyHz: 0,
      spectralCentroidHz: 0,
      lowEnergyRatio: 0,
      midEnergyRatio: 0,
      highEnergyRatio: 0,
      rms: rms,
      sampleRate: parsed.sampleRate,
      frameCount: parsed.frameCount,
      fftSize: fftSize,
      spectrum: List<double>.unmodifiable(spectrum),
    );
  }
  var refinedBin = peakBin.toDouble();
  if (peakBin > 1 && peakBin < half) {
    final left = magnitudes[peakBin - 1];
    final center = magnitudes[peakBin];
    final right = magnitudes[peakBin + 1];
    final denominator = left - 2 * center + right;
    if (denominator.abs() > 1e-12) {
      final delta = 0.5 * (left - right) / denominator;
      if (delta.isFinite) {
        refinedBin = (peakBin + delta.clamp(-0.5, 0.5)).toDouble();
      }
    }
  }
  refinedBin = refinedBin.clamp(1.0, half.toDouble()).toDouble();
  final binWidth = parsed.sampleRate / fftSize;
  final dominantFrequencyHz = refinedBin * binWidth;
  var magnitudeSum = 0.0;
  var weightedFrequencySum = 0.0;
  var lowEnergy = 0.0;
  var midEnergy = 0.0;
  var highEnergy = 0.0;
  for (var bin = 1; bin <= half; bin++) {
    final frequency = bin * binWidth;
    final magnitude = magnitudes[bin];
    final power = accumulatedPower[bin];
    magnitudeSum += magnitude;
    weightedFrequencySum += frequency * magnitude;
    if (frequency < 250) {
      lowEnergy += power;
    } else if (frequency < 4000) {
      midEnergy += power;
    } else {
      highEnergy += power;
    }
  }
  final totalEnergy = lowEnergy + midEnergy + highEnergy;
  final nyquist = parsed.sampleRate / 2.0;
  const minimumFrequency = 20.0;
  if (nyquist > minimumFrequency) {
    final logRange = nyquist / minimumFrequency;
    final rawBands = List<double>.filled(spectrumLength, 0);
    for (var band = 0; band < spectrumLength; band++) {
      final startFrequency =
          minimumFrequency *
          math.pow(logRange, band / spectrumLength).toDouble();
      final endFrequency =
          minimumFrequency *
          math.pow(logRange, (band + 1) / spectrumLength).toDouble();
      final startBin = (startFrequency / binWidth)
          .floor()
          .clamp(1, half)
          .toInt();
      final endBin = (endFrequency / binWidth)
          .ceil()
          .clamp(startBin, half)
          .toInt();
      var bandMaximum = 0.0;
      for (var bin = startBin; bin <= endBin; bin++) {
        if (magnitudes[bin] > bandMaximum) bandMaximum = magnitudes[bin];
      }
      rawBands[band] = bandMaximum;
    }
    final maxBand = rawBands.reduce(math.max);
    if (maxBand > 0) {
      for (var band = 0; band < spectrumLength; band++) {
        spectrum[band] = (rawBands[band] / maxBand).clamp(0.0, 1.0).toDouble();
      }
    }
  }
  return WavSpectrumStats(
    dominantFrequencyHz: dominantFrequencyHz,
    spectralCentroidHz: magnitudeSum > 0
        ? weightedFrequencySum / magnitudeSum
        : 0,
    lowEnergyRatio: totalEnergy > 0 ? lowEnergy / totalEnergy : 0,
    midEnergyRatio: totalEnergy > 0 ? midEnergy / totalEnergy : 0,
    highEnergyRatio: totalEnergy > 0 ? highEnergy / totalEnergy : 0,
    rms: rms,
    sampleRate: parsed.sampleRate,
    frameCount: parsed.frameCount,
    fftSize: fftSize,
    spectrum: List<double>.unmodifiable(spectrum),
  );
}

/// Adds leading and/or trailing silence to PCM or IEEE float WAV audio.
Uint8List insertWavSilence(
  Uint8List bytes, {
  double leadingSeconds = 0,
  double trailingSeconds = 0,
}) {
  if (!leadingSeconds.isFinite || leadingSeconds < 0 || leadingSeconds > 600) {
    throw ArgumentError('Leading silence must be between 0 and 600 seconds.');
  }
  if (!trailingSeconds.isFinite ||
      trailingSeconds < 0 ||
      trailingSeconds > 600) {
    throw ArgumentError('Trailing silence must be between 0 and 600 seconds.');
  }
  if (leadingSeconds == 0 && trailingSeconds == 0) {
    throw ArgumentError(
      'Enter leading or trailing silence greater than 0 seconds.',
    );
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Silence insertion supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  final leadingFrames = (leadingSeconds * parsed.sampleRate).round();
  final trailingFrames = (trailingSeconds * parsed.sampleRate).round();
  if (leadingFrames == 0 && trailingFrames == 0) {
    throw ArgumentError('Silence duration is too short for this sample rate.');
  }
  final silenceFrame = Uint8List(parsed.blockAlign);
  if (parsed.audioFormat == 1 && parsed.bitsPerSample == 8) {
    silenceFrame.fillRange(0, silenceFrame.length, 128);
  }
  final builder = BytesBuilder(copy: false);
  for (var frame = 0; frame < leadingFrames; frame++) {
    builder.add(silenceFrame);
  }
  builder.add(parsed.dataBytes);
  for (var frame = 0; frame < trailingFrames; frame++) {
    builder.add(silenceFrame);
  }
  final dataBytes = builder.toBytes();
  final padded = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: dataBytes,
  );
  return _buildWav(padded, dataBytes);
}

/// Shapes WAV amplitude with an attack, decay, sustain, and release envelope.
Uint8List applyWavEnvelope(
  Uint8List bytes, {
  double attackSeconds = 0.05,
  double decaySeconds = 0.05,
  double sustainLevel = 0.7,
  double releaseSeconds = 0.1,
}) {
  for (final entry in {
    'Attack': attackSeconds,
    'Decay': decaySeconds,
    'Release': releaseSeconds,
  }.entries) {
    final value = entry.value;
    if (!value.isFinite || value < 0 || value > 60) {
      throw ArgumentError('${entry.key} must be between 0 and 60 seconds.');
    }
  }
  if (!sustainLevel.isFinite || sustainLevel < 0 || sustainLevel > 1) {
    throw ArgumentError('Sustain level must be between 0 and 1.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Envelope shaping supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  final totalFrames = parsed.frameCount;
  var attackFrames = (attackSeconds * parsed.sampleRate).round();
  var decayFrames = (decaySeconds * parsed.sampleRate).round();
  var releaseFrames = (releaseSeconds * parsed.sampleRate).round();
  final phaseSum = attackFrames + decayFrames + releaseFrames;
  if (phaseSum > totalFrames && phaseSum > 0) {
    final scale = totalFrames / phaseSum;
    attackFrames = (attackFrames * scale).floor();
    decayFrames = (decayFrames * scale).floor();
    releaseFrames = (releaseFrames * scale).floor();
  }
  final decayEnd = attackFrames + decayFrames;
  final releaseStart = totalFrames - releaseFrames;
  double gainFor(int frame) {
    if (attackFrames > 0 && frame < attackFrames) {
      return attackFrames == 1 ? 1.0 : frame / (attackFrames - 1);
    }
    if (decayFrames > 0 && frame < decayEnd) {
      final offset = frame - attackFrames;
      final progress = (offset + 1) / decayFrames;
      return 1.0 + (sustainLevel - 1.0) * progress;
    }
    if (releaseFrames > 0 && frame >= releaseStart) {
      if (releaseFrames == 1) return 0.0;
      final offset = frame - releaseStart;
      return sustainLevel * (releaseFrames - 1 - offset) / (releaseFrames - 1);
    }
    return sustainLevel;
  }

  final output = Uint8List(parsed.dataBytes.length);
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final outputView = ByteData.sublistView(output);
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  for (var frame = 0; frame < totalFrames; frame++) {
    final gain = gainFor(frame);
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final sampleOffset = frameOffset + channel * bytesPerSample;
      final sample = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        sampleOffset,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      _writeNormalizedSample(
        output,
        outputView,
        sampleOffset,
        parsed.audioFormat,
        parsed.bitsPerSample,
        sample * gain,
      );
    }
  }
  final shaped = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(shaped, output);
}

class WavDynamicsStats {
  const WavDynamicsStats({
    required this.peakLinear,
    required this.rmsLinear,
    required this.peakDbfs,
    required this.rmsDbfs,
    required this.crestFactorDb,
    required this.clippedSamples,
    required this.frameCount,
    required this.sampleRate,
    required this.channels,
    required this.bitsPerSample,
  });

  final double peakLinear;
  final double rmsLinear;
  final double peakDbfs;
  final double rmsDbfs;
  final double crestFactorDb;
  final int clippedSamples;
  final int frameCount;
  final int sampleRate;
  final int channels;
  final int bitsPerSample;
}

double _linearToDbfs(double linear) {
  if (!linear.isFinite || linear <= 0) return -120.0;
  final db = 20.0 * math.log(linear) / math.ln10;
  return db < -120.0 ? -120.0 : db;
}

/// Measures peak, RMS, crest factor, and clipping for WAV audio.
WavDynamicsStats analyzeWavDynamics(Uint8List bytes) {
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Dynamics analysis supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  final view = ByteData.sublistView(parsed.dataBytes);
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  var peak = 0.0;
  var sumSquares = 0.0;
  var sampleCount = 0;
  var clipped = 0;
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final sample = _readNormalizedSample(
        parsed.dataBytes,
        view,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      final absolute = sample.abs();
      if (absolute > peak) peak = absolute;
      if (absolute >= 0.999) clipped++;
      sumSquares += sample * sample;
      sampleCount++;
    }
  }
  final rms = sampleCount == 0 ? 0.0 : math.sqrt(sumSquares / sampleCount);
  final peakDbfs = _linearToDbfs(peak);
  final rmsDbfs = _linearToDbfs(rms);
  final crestFactorDb = (peak > 0 && rms > 0) ? _linearToDbfs(peak / rms) : 0.0;
  return WavDynamicsStats(
    peakLinear: peak,
    rmsLinear: rms,
    peakDbfs: peakDbfs,
    rmsDbfs: rmsDbfs,
    crestFactorDb: crestFactorDb,
    clippedSamples: clipped,
    frameCount: parsed.frameCount,
    sampleRate: parsed.sampleRate,
    channels: parsed.channels,
    bitsPerSample: parsed.bitsPerSample,
  );
}

class WavSilenceRegion {
  const WavSilenceRegion({
    required this.startSeconds,
    required this.endSeconds,
  });

  final double startSeconds;
  final double endSeconds;

  double get durationSeconds => endSeconds - startSeconds;
}

/// Finds contiguous silent regions below [thresholdDb] in WAV audio.
List<WavSilenceRegion> findWavSilenceRegions(
  Uint8List bytes, {
  double thresholdDb = -50,
  double minDurationSeconds = 0.2,
}) {
  if (!thresholdDb.isFinite || thresholdDb < -120 || thresholdDb > 0) {
    throw ArgumentError('Silence threshold must be between -120 dB and 0 dB.');
  }
  if (!minDurationSeconds.isFinite ||
      minDurationSeconds < 0 ||
      minDurationSeconds > 600) {
    throw ArgumentError('Minimum duration must be between 0 and 600 seconds.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Silence detection supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  final threshold = math.pow(10, thresholdDb / 20).toDouble();
  final view = ByteData.sublistView(parsed.dataBytes);
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final regions = <WavSilenceRegion>[];
  int? regionStart;
  void closeRegion(int endExclusive) {
    final start = regionStart;
    if (start == null) return;
    final startSeconds = start / parsed.sampleRate;
    final endSeconds = endExclusive / parsed.sampleRate;
    if (endSeconds - startSeconds >= minDurationSeconds - 1e-9) {
      regions.add(
        WavSilenceRegion(startSeconds: startSeconds, endSeconds: endSeconds),
      );
    }
    regionStart = null;
  }

  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    var peak = 0.0;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final sample = _readNormalizedSample(
        parsed.dataBytes,
        view,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      ).abs();
      if (sample > peak) peak = sample;
    }
    final silent = peak <= threshold;
    if (silent && regionStart == null) {
      regionStart = frame;
    } else if (!silent && regionStart != null) {
      closeRegion(frame);
    }
  }
  if (regionStart != null) closeRegion(parsed.frameCount);
  return regions;
}

/// Crossfades two same-format WAV files over [crossfadeSeconds].
Uint8List crossfadeWavs(
  Uint8List firstBytes,
  Uint8List secondBytes, {
  double crossfadeSeconds = 1.0,
  bool equalPower = true,
}) {
  if (!crossfadeSeconds.isFinite ||
      crossfadeSeconds <= 0 ||
      crossfadeSeconds > 600) {
    throw ArgumentError(
      'Crossfade duration must be greater than 0 and no more than 600 seconds.',
    );
  }
  final first = _parseWav(firstBytes);
  final second = _parseWav(secondBytes);
  if (first.frameCount == 0 || second.frameCount == 0) {
    throw ArgumentError('Both WAV files must contain audio samples.');
  }
  if (!_supportsSampleProcessing(first) || !_supportsSampleProcessing(second)) {
    throw ArgumentError(
      'Crossfading supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (first.audioFormat != second.audioFormat ||
      first.channels != second.channels ||
      first.sampleRate != second.sampleRate ||
      first.bitsPerSample != second.bitsPerSample ||
      first.blockAlign != second.blockAlign) {
    throw ArgumentError(
      'Both WAV files must use the same encoding, sample rate, channels, and bit depth.',
    );
  }
  var fadeFrames = (crossfadeSeconds * first.sampleRate).round();
  final maxFade = math.min(first.frameCount, second.frameCount);
  if (fadeFrames > maxFade) fadeFrames = maxFade;
  if (fadeFrames < 1) {
    throw ArgumentError(
      'Crossfade duration is too short for this sample rate.',
    );
  }
  final firstFrames = first.frameCount;
  final secondFrames = second.frameCount;
  final nonOverlapFrames = firstFrames - fadeFrames;
  final totalFrames = firstFrames + secondFrames - fadeFrames;
  final blockAlign = first.blockAlign;
  final output = Uint8List(totalFrames * blockAlign);
  output.setRange(0, nonOverlapFrames * blockAlign, first.dataBytes, 0);
  final tailStart = firstFrames * blockAlign;
  output.setRange(
    tailStart,
    tailStart + (secondFrames - fadeFrames) * blockAlign,
    second.dataBytes,
    fadeFrames * blockAlign,
  );
  final firstView = ByteData.sublistView(first.dataBytes);
  final secondView = ByteData.sublistView(second.dataBytes);
  final outputView = ByteData.sublistView(output);
  final bytesPerSample = first.bitsPerSample ~/ 8;
  for (var index = 0; index < fadeFrames; index++) {
    final progress = fadeFrames == 1 ? 0.5 : index / (fadeFrames - 1);
    final double firstWeight;
    final double secondWeight;
    if (equalPower) {
      final angle = progress * math.pi / 2;
      firstWeight = math.cos(angle);
      secondWeight = math.sin(angle);
    } else {
      firstWeight = 1.0 - progress;
      secondWeight = progress;
    }
    final firstFrameOffset = (nonOverlapFrames + index) * blockAlign;
    final secondFrameOffset = index * blockAlign;
    final outputFrameOffset = (nonOverlapFrames + index) * blockAlign;
    for (var channel = 0; channel < first.channels; channel++) {
      final channelOffset = channel * bytesPerSample;
      final firstSample = _readNormalizedSample(
        first.dataBytes,
        firstView,
        firstFrameOffset + channelOffset,
        first.audioFormat,
        first.bitsPerSample,
      );
      final secondSample = _readNormalizedSample(
        second.dataBytes,
        secondView,
        secondFrameOffset + channelOffset,
        second.audioFormat,
        second.bitsPerSample,
      );
      _writeNormalizedSample(
        output,
        outputView,
        outputFrameOffset + channelOffset,
        first.audioFormat,
        first.bitsPerSample,
        firstSample * firstWeight + secondSample * secondWeight,
      );
    }
  }
  final mixed = _ParsedWav(
    audioFormat: first.audioFormat,
    channels: first.channels,
    sampleRate: first.sampleRate,
    bitsPerSample: first.bitsPerSample,
    blockAlign: first.blockAlign,
    byteRate: first.byteRate,
    fmtPayload: first.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(mixed, output);
}

/// Shifts WAV pitch by [semitones] while preserving the original duration.
Uint8List shiftWavPitch(Uint8List bytes, {double semitones = 0}) {
  if (!semitones.isFinite || semitones < -24 || semitones > 24) {
    throw ArgumentError('Pitch shift must be between -24 and 24 semitones.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Pitch shifting supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (semitones.abs() < 1e-9) {
    return Uint8List.fromList(bytes);
  }
  final ratio = math.pow(2, semitones / 12).toDouble();
  final frameCount = parsed.frameCount;
  final channels = parsed.channels;
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final source = List.generate(channels, (channel) {
    final samples = List<double>.filled(frameCount, 0);
    for (var frame = 0; frame < frameCount; frame++) {
      samples[frame] = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        frame * parsed.blockAlign + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
    }
    return samples;
  });
  final stretchedLength = math.max(1, (frameCount * ratio).round());
  var grainSize = math.max(64, (parsed.sampleRate * 0.03).round()).toInt();
  if (grainSize.isOdd) grainSize++;
  final hop = grainSize ~/ 2;
  final analysisHop = hop / ratio;
  final stretched = List.generate(
    channels,
    (_) => List<double>.filled(stretchedLength, 0),
  );
  final windowSum = List<double>.filled(stretchedLength, 0);
  final window = List<double>.generate(
    grainSize,
    (index) => 0.5 * (1 - math.cos(2 * math.pi * index / (grainSize - 1))),
  );
  final grainCount = (stretchedLength / hop).ceil() + 1;
  var previousSourceStart = 0;
  for (var grain = 0; grain < grainCount; grain++) {
    final outStart = grain * hop;
    if (outStart >= stretchedLength) break;
    final desiredStart = (grain * analysisHop).round();
    if (desiredStart >= frameCount) break;
    var srcStart = desiredStart;
    if (grain > 0) {
      final searchRadius = math
          .min(hop ~/ 2, (analysisHop / 2).round())
          .clamp(4, hop)
          .toInt();
      final continuationStart = previousSourceStart + hop;
      if (continuationStart + hop <= frameCount) {
        final minCandidate = math.max(0, desiredStart - searchRadius);
        final maxCandidate = math.min(
          frameCount - hop,
          desiredStart + searchRadius,
        );
        var bestScore = double.infinity;
        for (
          var candidate = minCandidate;
          candidate <= maxCandidate;
          candidate++
        ) {
          var score = 0.0;
          for (var j = 0; j < hop; j++) {
            for (var channel = 0; channel < channels; channel++) {
              final difference =
                  source[channel][continuationStart + j] -
                  source[channel][candidate + j];
              score += difference * difference;
            }
          }
          if (score < bestScore) {
            bestScore = score;
            srcStart = candidate;
          }
        }
      }
    }
    previousSourceStart = srcStart;
    for (var i = 0; i < grainSize; i++) {
      final outIndex = outStart + i;
      if (outIndex >= stretchedLength) break;
      final srcIndex = srcStart + i;
      if (srcIndex >= frameCount) break;
      final weight = window[i];
      if (weight == 0) continue;
      for (var channel = 0; channel < channels; channel++) {
        stretched[channel][outIndex] += source[channel][srcIndex] * weight;
      }
      windowSum[outIndex] += weight;
    }
  }
  for (var channel = 0; channel < channels; channel++) {
    final buffer = stretched[channel];
    for (var index = 0; index < stretchedLength; index++) {
      final weight = windowSum[index];
      if (weight > 1e-6) buffer[index] /= weight;
    }
  }
  final output = Uint8List(parsed.dataBytes.length);
  final outputView = ByteData.sublistView(output);
  final step = frameCount <= 1 ? 0.0 : stretchedLength / frameCount;
  for (var frame = 0; frame < frameCount; frame++) {
    final position = frame * step;
    final index = position.floor().clamp(0, stretchedLength - 1).toInt();
    final nextIndex = index + 1 < stretchedLength ? index + 1 : index;
    final fraction = position - index;
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < channels; channel++) {
      final buffer = stretched[channel];
      final sample =
          buffer[index] + (buffer[nextIndex] - buffer[index]) * fraction;
      _writeNormalizedSample(
        output,
        outputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
        sample,
      );
    }
  }
  final shifted = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(shifted, output);
}

/// Time-stretches WAV audio by [factor] while preserving pitch.
Uint8List stretchWavTime(Uint8List bytes, {double factor = 1.5}) {
  if (!factor.isFinite || factor < 0.25 || factor > 4) {
    throw ArgumentError('Time stretch factor must be between 0.25 and 4.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Time stretching supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if ((factor - 1).abs() < 1e-9) {
    return Uint8List.fromList(bytes);
  }
  final frameCount = parsed.frameCount;
  final channels = parsed.channels;
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final source = List.generate(channels, (channel) {
    final samples = List<double>.filled(frameCount, 0);
    for (var frame = 0; frame < frameCount; frame++) {
      samples[frame] = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        frame * parsed.blockAlign + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
    }
    return samples;
  });
  final stretchedLength = math.max(1, (frameCount * factor).round());
  var grainSize = math.max(64, (parsed.sampleRate * 0.03).round()).toInt();
  if (grainSize.isOdd) grainSize++;
  final hop = grainSize ~/ 2;
  final analysisHop = hop / factor;
  final stretched = List.generate(
    channels,
    (_) => List<double>.filled(stretchedLength, 0),
  );
  final windowSum = List<double>.filled(stretchedLength, 0);
  final window = List<double>.generate(
    grainSize,
    (index) => 0.5 * (1 - math.cos(2 * math.pi * index / (grainSize - 1))),
  );
  final grainCount = (stretchedLength / hop).ceil() + 1;
  var previousSourceStart = 0;
  for (var grain = 0; grain < grainCount; grain++) {
    final outStart = grain * hop;
    if (outStart >= stretchedLength) break;
    final desiredStart = (grain * analysisHop).round();
    if (desiredStart >= frameCount) break;
    var srcStart = desiredStart;
    if (grain > 0) {
      final searchRadius = math
          .min(hop ~/ 2, ((analysisHop - hop).abs() / 2).floor())
          .toInt();
      final continuationStart = previousSourceStart + hop;
      if (searchRadius >= 2 && continuationStart + hop <= frameCount) {
        final minCandidate = math.max(0, desiredStart - searchRadius);
        final maxCandidate = math.min(
          frameCount - hop,
          desiredStart + searchRadius,
        );
        if (maxCandidate >= minCandidate) {
          var bestScore = double.infinity;
          for (
            var candidate = minCandidate;
            candidate <= maxCandidate;
            candidate++
          ) {
            var score = 0.0;
            for (var j = 0; j < hop; j++) {
              for (var channel = 0; channel < channels; channel++) {
                final difference =
                    source[channel][continuationStart + j] -
                    source[channel][candidate + j];
                score += difference * difference;
              }
            }
            if (score < bestScore) {
              bestScore = score;
              srcStart = candidate;
            }
          }
        }
      }
    }
    previousSourceStart = srcStart;
    for (var i = 0; i < grainSize; i++) {
      final outIndex = outStart + i;
      if (outIndex >= stretchedLength) break;
      final srcIndex = srcStart + i;
      if (srcIndex >= frameCount) break;
      final weight = window[i];
      if (weight == 0) continue;
      for (var channel = 0; channel < channels; channel++) {
        stretched[channel][outIndex] += source[channel][srcIndex] * weight;
      }
      windowSum[outIndex] += weight;
    }
  }
  for (var channel = 0; channel < channels; channel++) {
    final buffer = stretched[channel];
    for (var index = 0; index < stretchedLength; index++) {
      final weight = windowSum[index];
      if (weight > 1e-6) buffer[index] /= weight;
    }
  }
  final output = Uint8List(stretchedLength * parsed.blockAlign);
  final outputView = ByteData.sublistView(output);
  for (var frame = 0; frame < stretchedLength; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < channels; channel++) {
      _writeNormalizedSample(
        output,
        outputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
        stretched[channel][frame],
      );
    }
  }
  final stretchedWav = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(stretchedWav, output);
}

img.ColorRgba8 _lerpSpectrogramColor(
  double amount,
  List<int> start,
  List<int> end,
) {
  final t = amount.clamp(0.0, 1.0).toDouble();
  int mix(int first, int second) => (first + (second - first) * t).round();
  return img.ColorRgba8(
    mix(start[0], end[0]),
    mix(start[1], end[1]),
    mix(start[2], end[2]),
    255,
  );
}

img.ColorRgba8 _spectrogramColor(double value) {
  final t = value.clamp(0.0, 1.0).toDouble();
  if (t <= 0.25) {
    return _lerpSpectrogramColor(t / 0.25, [8, 12, 32], [40, 20, 100]);
  }
  if (t <= 0.5) {
    return _lerpSpectrogramColor(
      (t - 0.25) / 0.25,
      [40, 20, 100],
      [130, 30, 120],
    );
  }
  if (t <= 0.75) {
    return _lerpSpectrogramColor(
      (t - 0.5) / 0.25,
      [130, 30, 120],
      [220, 80, 50],
    );
  }
  return _lerpSpectrogramColor(
    (t - 0.75) / 0.25,
    [220, 80, 50],
    [255, 240, 120],
  );
}

/// Renders a WAV file as a colored spectrogram PNG.
Uint8List renderWavSpectrogram(
  Uint8List bytes, {
  int width = 512,
  int height = 256,
  int fftSize = 1024,
}) {
  if (width < 32 || width > 2048) {
    throw ArgumentError(
      'Spectrogram width must be between 32 and 2048 pixels.',
    );
  }
  if (height < 32 || height > 1024) {
    throw ArgumentError(
      'Spectrogram height must be between 32 and 1024 pixels.',
    );
  }
  if (fftSize < 64 || fftSize > 4096 || (fftSize & (fftSize - 1)) != 0) {
    throw ArgumentError(
      'FFT size must be a power of two between 64 and 4096 samples.',
    );
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Spectrogram rendering supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  final half = fftSize ~/ 2;
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final view = ByteData.sublistView(parsed.dataBytes);
  final window = List<double>.generate(
    fftSize,
    (index) => 0.5 * (1 - math.cos(2 * math.pi * index / (fftSize - 1))),
  );
  final magnitudes = List<double>.filled(width * height, 0);
  var maxMagnitude = 0.0;
  final maxStart = parsed.frameCount - fftSize;
  for (var column = 0; column < width; column++) {
    final start = maxStart <= 0
        ? 0
        : (maxStart * column / math.max(1, width - 1)).round();
    final real = List<double>.filled(fftSize, 0);
    final imag = List<double>.filled(fftSize, 0);
    for (var index = 0; index < fftSize; index++) {
      final frameIndex = start + index;
      if (frameIndex >= parsed.frameCount) break;
      final frameOffset = frameIndex * parsed.blockAlign;
      var sample = 0.0;
      for (var channel = 0; channel < parsed.channels; channel++) {
        sample += _readNormalizedSample(
          parsed.dataBytes,
          view,
          frameOffset + channel * bytesPerSample,
          parsed.audioFormat,
          parsed.bitsPerSample,
        );
      }
      real[index] = (sample / parsed.channels) * window[index];
    }
    _fftInPlace(real, imag);
    final binMagnitudes = List<double>.filled(half + 1, 0);
    for (var bin = 0; bin <= half; bin++) {
      binMagnitudes[bin] = math.sqrt(
        real[bin] * real[bin] + imag[bin] * imag[bin],
      );
    }
    for (var row = 0; row < height; row++) {
      final lowFraction = (height - row - 1) / height;
      final highFraction = (height - row) / height;
      final startBin = (lowFraction * half).floor().clamp(0, half - 1).toInt();
      final endBin = (highFraction * half)
          .ceil()
          .clamp(startBin + 1, half + 1)
          .toInt();
      var power = 0.0;
      for (var bin = startBin; bin < endBin; bin++) {
        power += binMagnitudes[bin] * binMagnitudes[bin];
      }
      final magnitude = math.sqrt(power / (endBin - startBin));
      magnitudes[row * width + column] = magnitude;
      if (magnitude > maxMagnitude) maxMagnitude = magnitude;
    }
  }
  final output = img.Image(width: width, height: height, numChannels: 4);
  if (maxMagnitude <= 1e-12) {
    final dark = _spectrogramColor(0);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        output.setPixelRgba(
          x,
          y,
          dark.r.toInt(),
          dark.g.toInt(),
          dark.b.toInt(),
          255,
        );
      }
    }
  } else {
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final magnitude = magnitudes[y * width + x];
        final decibels = magnitude <= 1e-12
            ? -120.0
            : 20 * math.log(magnitude / maxMagnitude) / math.ln10;
        final normalized = ((decibels + 80) / 80).clamp(0.0, 1.0).toDouble();
        final color = _spectrogramColor(math.pow(normalized, 0.75).toDouble());
        output.setPixelRgba(
          x,
          y,
          color.r.toInt(),
          color.g.toInt(),
          color.b.toInt(),
          255,
        );
      }
    }
  }
  return Uint8List.fromList(img.encodePng(output));
}

class WavTempoResult {
  const WavTempoResult({
    required this.bpm,
    required this.confidence,
    required this.durationSeconds,
    required this.sampleRate,
    required this.frameCount,
    required this.onsetCount,
  });

  final double bpm;
  final double confidence;
  final double durationSeconds;
  final int sampleRate;
  final int frameCount;
  final int onsetCount;
}

/// Estimates tempo in BPM from a WAV file using onset flux autocorrelation.
WavTempoResult analyzeWavTempo(
  Uint8List bytes, {
  double minBpm = 60,
  double maxBpm = 200,
}) {
  if (!minBpm.isFinite ||
      !maxBpm.isFinite ||
      minBpm < 30 ||
      maxBpm > 300 ||
      minBpm >= maxBpm) {
    throw ArgumentError(
      'BPM range must stay within 30–300 BPM with minBpm less than maxBpm.',
    );
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Tempo detection supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  final durationSeconds = parsed.frameCount / parsed.sampleRate;
  if (durationSeconds < 1.0) {
    throw ArgumentError(
      'WAV must be at least 1 second long to estimate tempo.',
    );
  }
  final hop = math.max(1, (parsed.sampleRate / 100).round());
  final envelopeFrames = parsed.frameCount ~/ hop;
  if (envelopeFrames < 4) {
    throw ArgumentError('WAV is too short to analyze tempo.');
  }
  final framesPerSecond = parsed.sampleRate / hop;
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final view = ByteData.sublistView(parsed.dataBytes);
  final energy = List<double>.filled(envelopeFrames, 0);
  final sampleCount = hop * parsed.channels;
  for (var frame = 0; frame < envelopeFrames; frame++) {
    final startFrame = frame * hop;
    var sumSquares = 0.0;
    for (var offset = 0; offset < hop; offset++) {
      final frameIndex = startFrame + offset;
      if (frameIndex >= parsed.frameCount) break;
      final frameOffset = frameIndex * parsed.blockAlign;
      for (var channel = 0; channel < parsed.channels; channel++) {
        final sample = _readNormalizedSample(
          parsed.dataBytes,
          view,
          frameOffset + channel * bytesPerSample,
          parsed.audioFormat,
          parsed.bitsPerSample,
        );
        sumSquares += sample * sample;
      }
    }
    energy[frame] = sampleCount == 0 ? 0 : math.sqrt(sumSquares / sampleCount);
  }
  final onset = List<double>.filled(envelopeFrames, 0);
  var maxOnset = 0.0;
  for (var frame = 1; frame < envelopeFrames; frame++) {
    final difference = energy[frame] - energy[frame - 1];
    if (difference > 0) {
      onset[frame] = difference;
      if (difference > maxOnset) maxOnset = difference;
    }
  }
  final onsetThreshold = maxOnset * 0.1;
  var onsetCount = 0;
  for (final value in onset) {
    if (value > 0 && value >= onsetThreshold) onsetCount++;
  }
  if (maxOnset <= 1e-9 || onsetCount < 2) {
    return WavTempoResult(
      bpm: 0,
      confidence: 0,
      durationSeconds: durationSeconds,
      sampleRate: parsed.sampleRate,
      frameCount: parsed.frameCount,
      onsetCount: onsetCount,
    );
  }
  var meanOnset = 0.0;
  for (final value in onset) {
    meanOnset += value;
  }
  meanOnset /= envelopeFrames;
  final centered = List<double>.filled(envelopeFrames, 0);
  var totalEnergy = 0.0;
  for (var frame = 0; frame < envelopeFrames; frame++) {
    centered[frame] = onset[frame] - meanOnset;
    totalEnergy += centered[frame] * centered[frame];
  }
  if (totalEnergy <= 1e-12) {
    return WavTempoResult(
      bpm: 0,
      confidence: 0,
      durationSeconds: durationSeconds,
      sampleRate: parsed.sampleRate,
      frameCount: parsed.frameCount,
      onsetCount: onsetCount,
    );
  }
  final minLag = math.max(1, (60 * framesPerSecond / maxBpm).floor());
  var maxLag = (60 * framesPerSecond / minBpm).ceil();
  if (maxLag > envelopeFrames - 2) maxLag = envelopeFrames - 2;
  if (maxLag < minLag) {
    return WavTempoResult(
      bpm: 0,
      confidence: 0,
      durationSeconds: durationSeconds,
      sampleRate: parsed.sampleRate,
      frameCount: parsed.frameCount,
      onsetCount: onsetCount,
    );
  }
  final correlations = List<double>.filled(maxLag + 1, 0);
  var bestLag = minLag;
  var bestCorrelation = -double.infinity;
  for (var lag = minLag; lag <= maxLag; lag++) {
    var sum = 0.0;
    for (var frame = 0; frame < envelopeFrames - lag; frame++) {
      sum += centered[frame] * centered[frame + lag];
    }
    final correlation = sum / totalEnergy;
    correlations[lag] = correlation;
    if (correlation > bestCorrelation) {
      bestCorrelation = correlation;
      bestLag = lag;
    }
  }
  if (bestCorrelation <= 0) {
    return WavTempoResult(
      bpm: 0,
      confidence: 0,
      durationSeconds: durationSeconds,
      sampleRate: parsed.sampleRate,
      frameCount: parsed.frameCount,
      onsetCount: onsetCount,
    );
  }
  var refinedLag = bestLag.toDouble();
  if (bestLag > minLag && bestLag < maxLag) {
    final left = correlations[bestLag - 1];
    final right = correlations[bestLag + 1];
    final denominator = left - 2 * bestCorrelation + right;
    if (denominator.abs() > 1e-12) {
      final delta = 0.5 * (left - right) / denominator;
      if (delta.isFinite) {
        refinedLag = bestLag + delta.clamp(-0.5, 0.5);
      }
    }
  }
  final bpm = (60 * framesPerSecond / refinedLag).clamp(minBpm, maxBpm);
  return WavTempoResult(
    bpm: bpm.toDouble(),
    confidence: bestCorrelation.clamp(0.0, 1.0).toDouble(),
    durationSeconds: durationSeconds,
    sampleRate: parsed.sampleRate,
    frameCount: parsed.frameCount,
    onsetCount: onsetCount,
  );
}

class WavKeyResult {
  const WavKeyResult({
    required this.key,
    required this.tonicIndex,
    required this.mode,
    required this.confidence,
    required this.chroma,
  });

  final String key;
  final int tonicIndex;
  final String mode;
  final double confidence;
  final List<double> chroma;
}

const _wavKeyNoteNames = <String>[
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

const _majorKeyProfile = <double>[
  6.35,
  2.23,
  3.48,
  2.33,
  4.38,
  4.09,
  2.52,
  5.19,
  2.39,
  3.66,
  2.29,
  2.88,
];

const _minorKeyProfile = <double>[
  6.33,
  2.68,
  3.52,
  5.38,
  2.60,
  3.53,
  2.54,
  4.75,
  3.98,
  2.69,
  3.34,
  3.17,
];

double _pearsonCorrelation(List<double> first, List<double> second) {
  var meanFirst = 0.0;
  var meanSecond = 0.0;
  for (var index = 0; index < first.length; index++) {
    meanFirst += first[index];
    meanSecond += second[index];
  }
  meanFirst /= first.length;
  meanSecond /= second.length;
  var numerator = 0.0;
  var firstVariance = 0.0;
  var secondVariance = 0.0;
  for (var index = 0; index < first.length; index++) {
    final a = first[index] - meanFirst;
    final b = second[index] - meanSecond;
    numerator += a * b;
    firstVariance += a * a;
    secondVariance += b * b;
  }
  final denominator = math.sqrt(firstVariance * secondVariance);
  if (denominator <= 1e-12) return 0;
  return numerator / denominator;
}

/// Estimates the musical key of a WAV file from its chroma spectrum.
WavKeyResult analyzeWavKey(Uint8List bytes, {int maxFftSize = 2048}) {
  if (maxFftSize < 64 ||
      maxFftSize > 8192 ||
      (maxFftSize & (maxFftSize - 1)) != 0) {
    throw ArgumentError(
      'FFT size must be a power of two between 64 and 8192 samples.',
    );
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Key detection supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (parsed.frameCount < 64) {
    throw ArgumentError('WAV must contain at least 64 samples.');
  }
  var fftSize = 64;
  while (fftSize * 2 <= maxFftSize && fftSize * 2 <= parsed.frameCount) {
    fftSize *= 2;
  }
  final half = fftSize ~/ 2;
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final view = ByteData.sublistView(parsed.dataBytes);
  final window = List<double>.generate(
    fftSize,
    (index) => 0.5 * (1 - math.cos(2 * math.pi * index / (fftSize - 1))),
  );
  final hop = math.max(1, fftSize ~/ 2);
  final maxStart = parsed.frameCount - fftSize;
  final availableFrames = maxStart <= 0 ? 1 : (maxStart ~/ hop + 1);
  final analysisFrames = math.min(64, math.max(1, availableFrames));
  final frameStarts = <int>[];
  for (var index = 0; index < analysisFrames; index++) {
    if (maxStart <= 0 || analysisFrames == 1) {
      frameStarts.add(0);
    } else {
      frameStarts.add((maxStart * index / (analysisFrames - 1)).round());
    }
  }
  final chroma = List<double>.filled(12, 0);
  for (final start in frameStarts) {
    final real = List<double>.filled(fftSize, 0);
    final imag = List<double>.filled(fftSize, 0);
    for (var index = 0; index < fftSize; index++) {
      final frameIndex = start + index;
      if (frameIndex >= parsed.frameCount) break;
      final frameOffset = frameIndex * parsed.blockAlign;
      var sample = 0.0;
      for (var channel = 0; channel < parsed.channels; channel++) {
        sample += _readNormalizedSample(
          parsed.dataBytes,
          view,
          frameOffset + channel * bytesPerSample,
          parsed.audioFormat,
          parsed.bitsPerSample,
        );
      }
      real[index] = (sample / parsed.channels) * window[index];
    }
    _fftInPlace(real, imag);
    for (var bin = 1; bin <= half; bin++) {
      final frequency = bin * parsed.sampleRate / fftSize;
      if (frequency < 65 || frequency > 2500) continue;
      final midi = 69 + 12 * math.log(frequency / 440) / math.ln2;
      if (!midi.isFinite) continue;
      final note = midi.round();
      final pitchClass = ((note % 12) + 12) % 12;
      final magnitude = math.sqrt(
        real[bin] * real[bin] + imag[bin] * imag[bin],
      );
      chroma[pitchClass] += magnitude;
    }
  }
  var totalChroma = 0.0;
  for (final value in chroma) {
    totalChroma += value;
  }
  if (totalChroma <= 1e-12) {
    return WavKeyResult(
      key: 'Unknown',
      tonicIndex: -1,
      mode: '',
      confidence: 0,
      chroma: List<double>.unmodifiable(List<double>.filled(12, 0)),
    );
  }
  var bestTonic = 0;
  var bestMode = 'major';
  var bestCorrelation = -double.infinity;
  for (var tonic = 0; tonic < 12; tonic++) {
    final majorProfile = List<double>.generate(
      12,
      (pitchClass) => _majorKeyProfile[(pitchClass - tonic + 12) % 12],
    );
    final minorProfile = List<double>.generate(
      12,
      (pitchClass) => _minorKeyProfile[(pitchClass - tonic + 12) % 12],
    );
    final majorCorrelation = _pearsonCorrelation(chroma, majorProfile);
    if (majorCorrelation > bestCorrelation) {
      bestCorrelation = majorCorrelation;
      bestTonic = tonic;
      bestMode = 'major';
    }
    final minorCorrelation = _pearsonCorrelation(chroma, minorProfile);
    if (minorCorrelation > bestCorrelation) {
      bestCorrelation = minorCorrelation;
      bestTonic = tonic;
      bestMode = 'minor';
    }
  }
  final normalizedChroma = List<double>.unmodifiable(
    chroma.map((value) => value / totalChroma).toList(),
  );
  return WavKeyResult(
    key: '${_wavKeyNoteNames[bestTonic]} $bestMode',
    tonicIndex: bestTonic,
    mode: bestMode,
    confidence: bestCorrelation.clamp(0.0, 1.0).toDouble(),
    chroma: normalizedChroma,
  );
}

/// Generates a WAV metronome click track with accented downbeats.
Uint8List generateMetronomeWav({
  double bpm = 120,
  int beatsPerBar = 4,
  double durationSeconds = 10,
  int sampleRate = 44100,
  int channels = 1,
  int bitsPerSample = 16,
  double accentFrequency = 1000,
  double clickFrequency = 600,
  double clickMilliseconds = 20,
  double amplitude = 0.8,
}) {
  if (!bpm.isFinite || bpm < 20 || bpm > 300) {
    throw ArgumentError('BPM must be between 20 and 300.');
  }
  if (beatsPerBar < 1 || beatsPerBar > 16) {
    throw ArgumentError('Beats per bar must be between 1 and 16.');
  }
  if (!durationSeconds.isFinite ||
      durationSeconds <= 0 ||
      durationSeconds > 300) {
    throw ArgumentError('Duration must be between 0 and 300 seconds.');
  }
  if (sampleRate <= 0 || sampleRate > 1000000) {
    throw ArgumentError('Sample rate must be between 1 and 1000000 Hz.');
  }
  if (channels != 1 && channels != 2) {
    throw ArgumentError('Channels must be 1 (mono) or 2 (stereo).');
  }
  if (bitsPerSample != 8 &&
      bitsPerSample != 16 &&
      bitsPerSample != 24 &&
      bitsPerSample != 32) {
    throw ArgumentError('Bit depth must be 8, 16, 24, or 32-bit PCM.');
  }
  if (!amplitude.isFinite || amplitude < 0 || amplitude > 1) {
    throw ArgumentError('Amplitude must be between 0 and 1.');
  }
  if (!accentFrequency.isFinite ||
      accentFrequency <= 0 ||
      accentFrequency >= sampleRate / 2) {
    throw ArgumentError('Accent frequency must be between 0 and Nyquist.');
  }
  if (!clickFrequency.isFinite ||
      clickFrequency <= 0 ||
      clickFrequency >= sampleRate / 2) {
    throw ArgumentError('Click frequency must be between 0 and Nyquist.');
  }
  if (!clickMilliseconds.isFinite ||
      clickMilliseconds < 1 ||
      clickMilliseconds > 500) {
    throw ArgumentError('Click length must be between 1 and 500 ms.');
  }
  final frameCount = (durationSeconds * sampleRate).round();
  if (frameCount < 1) {
    throw ArgumentError(
      'Duration is too short to produce a sample at this sample rate.',
    );
  }
  final bytesPerSample = bitsPerSample ~/ 8;
  final blockAlign = channels * bytesPerSample;
  final data = Uint8List(frameCount * blockAlign);
  final view = ByteData.sublistView(data);
  final clickSamples = math.max(
    1,
    (clickMilliseconds / 1000 * sampleRate).round(),
  );
  for (var beat = 0; ; beat++) {
    final beatSeconds = beat * 60 / bpm;
    final startFrame = (beatSeconds * sampleRate).round();
    if (startFrame >= frameCount) break;
    final isAccent = beat % beatsPerBar == 0;
    final frequency = isAccent ? accentFrequency : clickFrequency;
    for (var offset = 0; offset < clickSamples; offset++) {
      final frameIndex = startFrame + offset;
      if (frameIndex >= frameCount) break;
      final progress = offset / clickSamples;
      final envelope = (1 - progress) * (1 - progress);
      final sample =
          amplitude *
          envelope *
          math.sin(2 * math.pi * frequency * offset / sampleRate);
      final frameOffset = frameIndex * blockAlign;
      for (var channel = 0; channel < channels; channel++) {
        final sampleOffset = frameOffset + channel * bytesPerSample;
        final existing = _readNormalizedSample(
          data,
          view,
          sampleOffset,
          1,
          bitsPerSample,
        );
        _writeNormalizedSample(
          data,
          view,
          sampleOffset,
          1,
          bitsPerSample,
          existing + sample,
        );
      }
    }
  }
  final fmtPayload = _buildPcmFmtPayload(
    1,
    channels,
    sampleRate,
    bitsPerSample,
  );
  final metronome = _ParsedWav(
    audioFormat: 1,
    channels: channels,
    sampleRate: sampleRate,
    bitsPerSample: bitsPerSample,
    blockAlign: blockAlign,
    byteRate: sampleRate * blockAlign,
    fmtPayload: fmtPayload,
    dataBytes: data,
  );
  return _buildWav(metronome, data);
}

/// Removes isolated clicks from WAV audio with a 5-sample median threshold.
Uint8List removeWavClicks(Uint8List bytes, {double threshold = 0.25}) {
  if (!threshold.isFinite || threshold < 0.05 || threshold > 0.9) {
    throw ArgumentError('Click threshold must be between 0.05 and 0.9.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Click removal supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (parsed.frameCount < 5) {
    return Uint8List.fromList(bytes);
  }
  final frameCount = parsed.frameCount;
  final channels = parsed.channels;
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final output = Uint8List(parsed.dataBytes.length);
  final outputView = ByteData.sublistView(output);
  final channelSamples = List.generate(channels, (channel) {
    final samples = List<double>.filled(frameCount, 0);
    for (var frame = 0; frame < frameCount; frame++) {
      samples[frame] = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        frame * parsed.blockAlign + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
    }
    return samples;
  });
  final cleaned = List.generate(
    channels,
    (channel) => List<double>.of(channelSamples[channel]),
  );
  for (var channel = 0; channel < channels; channel++) {
    final original = channelSamples[channel];
    final target = cleaned[channel];
    for (var frame = 2; frame < frameCount - 2; frame++) {
      final window = <double>[
        original[frame - 2],
        original[frame - 1],
        original[frame],
        original[frame + 1],
        original[frame + 2],
      ]..sort();
      final median = window[2];
      if ((original[frame] - median).abs() > threshold) {
        target[frame] = (original[frame - 1] + original[frame + 1]) / 2;
      }
    }
  }
  for (var frame = 0; frame < frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < channels; channel++) {
      _writeNormalizedSample(
        output,
        outputView,
        frameOffset + channel * bytesPerSample,
        parsed.audioFormat,
        parsed.bitsPerSample,
        cleaned[channel][frame],
      );
    }
  }
  final result = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(result, output);
}

/// Reduces sibilant high-frequency energy with a split-band envelope follower.
/// Samples above [thresholdDb] in the high band trigger broadband attenuation
/// governed by [ratio], [attackMs], and [releaseMs].
Uint8List applyWavDeEsser(
  Uint8List bytes, {
  double thresholdDb = -24,
  double ratio = 4,
  double frequencyHz = 6000,
  double attackMs = 1,
  double releaseMs = 60,
}) {
  if (!thresholdDb.isFinite || thresholdDb < -80 || thresholdDb > 0) {
    throw ArgumentError('Threshold must be between -80 and 0 dB.');
  }
  if (!ratio.isFinite || ratio < 1 || ratio > 20) {
    throw ArgumentError('Ratio must be between 1 and 20.');
  }
  if (!frequencyHz.isFinite || frequencyHz <= 0) {
    throw ArgumentError('Detection frequency must be greater than 0 Hz.');
  }
  if (!attackMs.isFinite || attackMs < 0.1 || attackMs > 50) {
    throw ArgumentError('Attack must be between 0.1 and 50 ms.');
  }
  if (!releaseMs.isFinite || releaseMs < 1 || releaseMs > 1000) {
    throw ArgumentError('Release must be between 1 and 1000 ms.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'De-essing supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (frequencyHz >= parsed.sampleRate / 2) {
    throw ArgumentError(
      'Detection frequency must be below half the sample rate.',
    );
  }
  final sampleRate = parsed.sampleRate;
  final dt = 1 / sampleRate;
  final rc = 1 / (2 * math.pi * frequencyHz);
  final lpAlpha = dt / (rc + dt);
  final attackCoef = math.exp(-1 / (sampleRate * attackMs / 1000));
  final releaseCoef = math.exp(-1 / (sampleRate * releaseMs / 1000));
  final slope = 1 - 1 / ratio;
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final output = Uint8List(parsed.dataBytes.length);
  final outputView = ByteData.sublistView(output);
  final lowPassState = List<double>.filled(parsed.channels, 0);
  final envelope = List<double>.filled(parsed.channels, 0);
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final offset = frameOffset + channel * bytesPerSample;
      final sample = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        offset,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      final low =
          lowPassState[channel] + lpAlpha * (sample - lowPassState[channel]);
      lowPassState[channel] = low;
      final high = (sample - low).abs();
      final current = envelope[channel];
      final coefficient = high > current ? attackCoef : releaseCoef;
      final updated = coefficient * current + (1 - coefficient) * high;
      envelope[channel] = updated;
      final envelopeDb = 20 * math.log(updated + 1e-12) / math.ln10;
      var gain = 1.0;
      if (envelopeDb > thresholdDb) {
        final reductionDb = math.min(24.0, (envelopeDb - thresholdDb) * slope);
        gain = math.pow(10, -reductionDb / 20).toDouble();
      }
      _writeNormalizedSample(
        output,
        outputView,
        offset,
        parsed.audioFormat,
        parsed.bitsPerSample,
        sample * gain,
      );
    }
  }
  final result = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(result, output);
}

/// Applies a second-order biquad notch filter at [frequencyHz] with quality [q].
/// Useful for removing hum or a narrow feedback tone while leaving other bands.
Uint8List applyWavNotchFilter(
  Uint8List bytes, {
  double frequencyHz = 1000,
  double q = 10,
}) {
  if (!frequencyHz.isFinite || frequencyHz <= 0) {
    throw ArgumentError('Notch frequency must be greater than 0 Hz.');
  }
  if (!q.isFinite || q < 0.1 || q > 50) {
    throw ArgumentError('Q must be between 0.1 and 50.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Notch filtering supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  if (frequencyHz >= parsed.sampleRate / 2) {
    throw ArgumentError('Notch frequency must be below half the sample rate.');
  }
  final w0 = 2 * math.pi * frequencyHz / parsed.sampleRate;
  final alpha = math.sin(w0) / (2 * q);
  final cosW0 = math.cos(w0);
  final a0 = 1 + alpha;
  final b0 = 1 / a0;
  final b1 = -2 * cosW0 / a0;
  final b2 = 1 / a0;
  final a1 = -2 * cosW0 / a0;
  final a2 = (1 - alpha) / a0;
  final bytesPerSample = parsed.bitsPerSample ~/ 8;
  final inputView = ByteData.sublistView(parsed.dataBytes);
  final output = Uint8List(parsed.dataBytes.length);
  final outputView = ByteData.sublistView(output);
  final state1 = List<double>.filled(parsed.channels, 0);
  final state2 = List<double>.filled(parsed.channels, 0);
  for (var frame = 0; frame < parsed.frameCount; frame++) {
    final frameOffset = frame * parsed.blockAlign;
    for (var channel = 0; channel < parsed.channels; channel++) {
      final offset = frameOffset + channel * bytesPerSample;
      final sample = _readNormalizedSample(
        parsed.dataBytes,
        inputView,
        offset,
        parsed.audioFormat,
        parsed.bitsPerSample,
      );
      final filtered = b0 * sample + state1[channel];
      state1[channel] = b1 * sample - a1 * filtered + state2[channel];
      state2[channel] = b2 * sample - a2 * filtered;
      _writeNormalizedSample(
        output,
        outputView,
        offset,
        parsed.audioFormat,
        parsed.bitsPerSample,
        filtered,
      );
    }
  }
  final result = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(result, output);
}

/// Repeats each fixed-length slice of WAV audio [repeats] times, producing a
/// stutter effect. The final partial slice is also repeated as-is.
Uint8List applyWavStutter(
  Uint8List bytes, {
  double sliceMs = 100,
  int repeats = 2,
}) {
  if (!sliceMs.isFinite || sliceMs < 5 || sliceMs > 2000) {
    throw ArgumentError('Slice length must be between 5 and 2000 ms.');
  }
  if (repeats < 2 || repeats > 16) {
    throw ArgumentError('Repeats must be between 2 and 16.');
  }
  final parsed = _parseWav(bytes);
  if (parsed.frameCount == 0) {
    throw ArgumentError('WAV file contains no audio samples.');
  }
  if (!_supportsSampleProcessing(parsed)) {
    throw ArgumentError(
      'Stutter supports 8/16/24/32-bit PCM and 32/64-bit float WAV files.',
    );
  }
  final framesPerSlice = math.max(
    1,
    (parsed.sampleRate * sliceMs / 1000).round(),
  );
  final blockAlign = parsed.blockAlign;
  var totalFrames = 0;
  for (var start = 0; start < parsed.frameCount; start += framesPerSlice) {
    final sliceFrames = math.min(framesPerSlice, parsed.frameCount - start);
    totalFrames += sliceFrames * repeats;
  }
  final output = Uint8List(totalFrames * blockAlign);
  var outputOffset = 0;
  for (var start = 0; start < parsed.frameCount; start += framesPerSlice) {
    final sliceFrames = math.min(framesPerSlice, parsed.frameCount - start);
    final byteCount = sliceFrames * blockAlign;
    final sourceOffset = start * blockAlign;
    for (var repeat = 0; repeat < repeats; repeat++) {
      output.setRange(
        outputOffset,
        outputOffset + byteCount,
        parsed.dataBytes,
        sourceOffset,
      );
      outputOffset += byteCount;
    }
  }
  final result = _ParsedWav(
    audioFormat: parsed.audioFormat,
    channels: parsed.channels,
    sampleRate: parsed.sampleRate,
    bitsPerSample: parsed.bitsPerSample,
    blockAlign: parsed.blockAlign,
    byteRate: parsed.byteRate,
    fmtPayload: parsed.fmtPayload,
    dataBytes: output,
  );
  return _buildWav(result, output);
}
