import 'dart:math' as math;
import 'dart:typed_data';

class DtmfDecodeResult {
  const DtmfDecodeResult({
    required this.digits,
    required this.sampleRate,
    required this.sampleCount,
    required this.durationSeconds,
    required this.frameCount,
    required this.toneFrameCount,
  });

  final String digits;
  final int sampleRate;
  final int sampleCount;
  final double durationSeconds;
  final int frameCount;
  final int toneFrameCount;

  bool get isEmpty => digits.isEmpty;
  String get durationLabel => '${durationSeconds.toStringAsFixed(2)} s';
  String get digitsLabel =>
      digits.isEmpty ? '(no DTMF tones detected)' : digits;
}

class _DecodedWavMono {
  const _DecodedWavMono({required this.sampleRate, required this.samples});

  final int sampleRate;
  final List<double> samples;
}

_DecodedWavMono _decodeMonoWav(Uint8List bytes) {
  if (bytes.length < 12 ||
      String.fromCharCodes(bytes.sublist(0, 4)) != 'RIFF' ||
      String.fromCharCodes(bytes.sublist(8, 12)) != 'WAVE') {
    throw const FormatException('Not a valid WAV file.');
  }
  final view = ByteData.sublistView(bytes);
  int? audioFormat;
  int? channels;
  int? sampleRate;
  int? bitsPerSample;
  int? dataOffset;
  int? dataLength;
  var offset = 12;
  while (offset + 8 <= bytes.length) {
    final chunkId = String.fromCharCodes(bytes.sublist(offset, offset + 4));
    final chunkSize = view.getUint32(offset + 4, Endian.little);
    final chunkStart = offset + 8;
    if (chunkStart + chunkSize > bytes.length) {
      throw FormatException('Truncated WAV chunk "$chunkId".');
    }
    if (chunkId == 'fmt ') {
      if (chunkSize < 16) {
        throw const FormatException('WAV fmt chunk is too short.');
      }
      audioFormat = view.getUint16(chunkStart, Endian.little);
      channels = view.getUint16(chunkStart + 2, Endian.little);
      sampleRate = view.getUint32(chunkStart + 4, Endian.little);
      bitsPerSample = view.getUint16(chunkStart + 14, Endian.little);
    } else if (chunkId == 'data' && dataOffset == null) {
      dataOffset = chunkStart;
      dataLength = chunkSize;
    }
    offset = chunkStart + chunkSize + (chunkSize.isOdd ? 1 : 0);
  }
  if (audioFormat == null ||
      channels == null ||
      sampleRate == null ||
      bitsPerSample == null) {
    throw const FormatException('WAV file is missing a fmt chunk.');
  }
  if (dataOffset == null || dataLength == null) {
    throw const FormatException('WAV file is missing a data chunk.');
  }
  if (sampleRate <= 0) {
    throw const FormatException('WAV sample rate must be greater than zero.');
  }
  if (channels < 1 || channels > 2) {
    throw FormatException('Unsupported WAV channel count $channels.');
  }
  if (audioFormat != 1 && audioFormat != 3) {
    throw FormatException(
      'Unsupported WAV format $audioFormat (expected PCM or IEEE float).',
    );
  }
  if (audioFormat == 1 &&
      bitsPerSample != 8 &&
      bitsPerSample != 16 &&
      bitsPerSample != 24 &&
      bitsPerSample != 32) {
    throw FormatException('Unsupported PCM bit depth $bitsPerSample.');
  }
  if (audioFormat == 3 && bitsPerSample != 32 && bitsPerSample != 64) {
    throw FormatException('Unsupported IEEE float bit depth $bitsPerSample.');
  }
  final bytesPerSample = bitsPerSample ~/ 8;
  final blockAlign = channels * bytesPerSample;
  if (dataLength % blockAlign != 0) {
    throw const FormatException(
      'WAV data chunk is not aligned to complete sample frames.',
    );
  }
  final frameCount = dataLength ~/ blockAlign;
  final samples = List<double>.filled(frameCount, 0);
  for (var frame = 0; frame < frameCount; frame++) {
    var sum = 0.0;
    for (var channel = 0; channel < channels; channel++) {
      final sampleOffset =
          dataOffset + frame * blockAlign + channel * bytesPerSample;
      double value;
      if (audioFormat == 1) {
        switch (bitsPerSample) {
          case 8:
            value = (bytes[sampleOffset] - 128) / 128.0;
          case 16:
            value = view.getInt16(sampleOffset, Endian.little) / 32768.0;
          case 24:
            var raw =
                bytes[sampleOffset] |
                (bytes[sampleOffset + 1] << 8) |
                (bytes[sampleOffset + 2] << 16);
            if ((raw & 0x800000) != 0) raw -= 0x1000000;
            value = raw / 8388608.0;
          default:
            value = view.getInt32(sampleOffset, Endian.little) / 2147483648.0;
        }
      } else if (bitsPerSample == 32) {
        final raw = view.getFloat32(sampleOffset, Endian.little);
        value = raw.isFinite ? raw : 0;
      } else {
        final raw = view.getFloat64(sampleOffset, Endian.little);
        value = raw.isFinite ? raw : 0;
      }
      sum += value;
    }
    samples[frame] = sum / channels;
  }
  return _DecodedWavMono(sampleRate: sampleRate, samples: samples);
}

double _goertzelPower(List<double> samples, double frequency, int sampleRate) {
  final omega = 2 * math.pi * frequency / sampleRate;
  final coefficient = 2 * math.cos(omega);
  var s1 = 0.0;
  var s2 = 0.0;
  for (final sample in samples) {
    final s0 = sample + coefficient * s1 - s2;
    s2 = s1;
    s1 = s0;
  }
  final power = s1 * s1 + s2 * s2 - coefficient * s1 * s2;
  return power < 0 ? 0 : power;
}

(int, double, double) _peakFrequency(List<double> powers) {
  var bestIndex = 0;
  var best = powers[0];
  var second = 0.0;
  for (var index = 1; index < powers.length; index++) {
    final value = powers[index];
    if (value > best) {
      second = best;
      best = value;
      bestIndex = index;
    } else if (value > second) {
      second = value;
    }
  }
  return (bestIndex, best, second);
}

const List<int> _dtmfLowFrequencies = [697, 770, 852, 941];
const List<int> _dtmfHighFrequencies = [1209, 1336, 1477, 1633];
const List<List<String>> _dtmfKeypad = [
  ['1', '2', '3', 'A'],
  ['4', '5', '6', 'B'],
  ['7', '8', '9', 'C'],
  ['*', '0', '#', 'D'],
];

/// Decodes DTMF digits from a PCM or IEEE float WAV byte buffer.
DtmfDecodeResult decodeDtmfWav(Uint8List bytes) {
  if (bytes.length > 32 * 1024 * 1024) {
    throw ArgumentError('WAV file must be at most 32 MB.');
  }
  final wav = _decodeMonoWav(bytes);
  final samples = wav.samples;
  final sampleRate = wav.sampleRate;
  final duration = samples.length / sampleRate;
  if (samples.length < 32) {
    return DtmfDecodeResult(
      digits: '',
      sampleRate: sampleRate,
      sampleCount: samples.length,
      durationSeconds: duration,
      frameCount: 0,
      toneFrameCount: 0,
    );
  }
  final frameSize = math.max(32, math.min(2048, (sampleRate * 0.025).round()));
  final hop = math.max(1, frameSize ~/ 2);
  final window = List<double>.generate(frameSize, (index) {
    return 0.5 - 0.5 * math.cos(2 * math.pi * index / (frameSize - 1));
  });
  final digitBuffer = StringBuffer();
  String? activeDigit;
  var activeFrames = 0;
  var totalFrames = 0;
  var toneFrames = 0;
  const minimumRunFrames = 2;

  void flushActive() {
    if (activeDigit != null && activeFrames >= minimumRunFrames) {
      digitBuffer.write(activeDigit);
    }
    activeDigit = null;
    activeFrames = 0;
  }

  for (var start = 0; start + frameSize <= samples.length; start += hop) {
    totalFrames++;
    final frame = List<double>.filled(frameSize, 0);
    var totalPower = 0.0;
    for (var index = 0; index < frameSize; index++) {
      final value = samples[start + index] * window[index];
      frame[index] = value;
      totalPower += value * value;
    }
    String? digit;
    if (totalPower > frameSize * 1e-7) {
      final rowPowers = [
        for (final frequency in _dtmfLowFrequencies)
          _goertzelPower(frame, frequency.toDouble(), sampleRate),
      ];
      final columnPowers = [
        for (final frequency in _dtmfHighFrequencies)
          _goertzelPower(frame, frequency.toDouble(), sampleRate),
      ];
      final (rowIndex, rowMax, rowSecond) = _peakFrequency(rowPowers);
      final (columnIndex, columnMax, columnSecond) = _peakFrequency(
        columnPowers,
      );
      final combined = 2 * (rowMax + columnMax) / (frameSize * totalPower);
      final dominant =
          rowMax >= rowSecond * 2.0 && columnMax >= columnSecond * 2.0;
      if (combined > 0.4 && dominant) {
        digit = _dtmfKeypad[rowIndex][columnIndex];
        toneFrames++;
      }
    }
    if (digit != null && digit == activeDigit) {
      activeFrames++;
    } else {
      flushActive();
      activeDigit = digit;
      activeFrames = digit == null ? 0 : 1;
    }
  }
  flushActive();
  return DtmfDecodeResult(
    digits: digitBuffer.toString(),
    sampleRate: sampleRate,
    sampleCount: samples.length,
    durationSeconds: duration,
    frameCount: totalFrames,
    toneFrameCount: toneFrames,
  );
}
