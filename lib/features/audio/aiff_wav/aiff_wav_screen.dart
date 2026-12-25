import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int aiffWavMaxInputBytes = 5000000;
const int aiffWavMaxOutputBytes = 10000000;

enum AiffWavFormat { aiff, wav }

extension AiffWavFormatLabel on AiffWavFormat {
  String get label => switch (this) {
    AiffWavFormat.aiff => 'AIFF',
    AiffWavFormat.wav => 'WAV',
  };
}

class PcmAudioData {
  const PcmAudioData({
    required this.sampleRate,
    required this.channels,
    required this.bitsPerSample,
    required this.pcmBytes,
  });

  final int sampleRate;
  final int channels;
  final int bitsPerSample;
  final Uint8List pcmBytes;

  int get bytesPerSample => bitsPerSample ~/ 8;
  int get frameSize => channels * bytesPerSample;
  int get frameCount => frameSize == 0 ? 0 : pcmBytes.length ~/ frameSize;
  double get durationSeconds => sampleRate == 0 ? 0 : frameCount / sampleRate;

  String get durationLabel {
    final totalMillis = (durationSeconds * 1000).round();
    final minutes = totalMillis ~/ 60000;
    final seconds = (totalMillis % 60000) ~/ 1000;
    final millis = totalMillis % 1000;
    if (minutes > 0) {
      return '${minutes}m ${seconds.toString().padLeft(2, '0')}s '
          '${millis.toString().padLeft(3, '0')}ms';
    }
    return '${seconds}s ${millis.toString().padLeft(3, '0')}ms';
  }

  String get channelLabel => switch (channels) {
    1 => 'mono',
    2 => 'stereo',
    _ => '$channels channels',
  };

  String get summaryLabel =>
      '$sampleRate Hz · $channelLabel · $bitsPerSample-bit PCM · '
      '$frameCount frame(s) · $durationLabel';
}

class AudioConversionResult {
  const AudioConversionResult({
    required this.sourceFormat,
    required this.targetFormat,
    required this.audio,
    required this.bytes,
  });

  final AiffWavFormat sourceFormat;
  final AiffWavFormat targetFormat;
  final PcmAudioData audio;
  final Uint8List bytes;
}

void _validateAiffWavBytes(List<int> bytes, {required String label}) {
  if (bytes.length > aiffWavMaxInputBytes) {
    throw ArgumentError('$label must be at most $aiffWavMaxInputBytes bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('$label bytes must be between 0 and 255.');
    }
  }
}

int _readUint16BE(List<int> bytes, int offset) =>
    (bytes[offset] << 8) | bytes[offset + 1];

int _readUint32BE(List<int> bytes, int offset) =>
    (bytes[offset] << 24) |
    (bytes[offset + 1] << 16) |
    (bytes[offset + 2] << 8) |
    bytes[offset + 3];

int _readUint16LE(List<int> bytes, int offset) =>
    bytes[offset] | (bytes[offset + 1] << 8);

int _readUint32LE(List<int> bytes, int offset) =>
    bytes[offset] |
    (bytes[offset + 1] << 8) |
    (bytes[offset + 2] << 16) |
    (bytes[offset + 3] << 24);

void _writeUint16BE(BytesBuilder out, int value) {
  out.addByte((value >> 8) & 0xFF);
  out.addByte(value & 0xFF);
}

void _writeUint32BE(BytesBuilder out, int value) {
  out.addByte((value >> 24) & 0xFF);
  out.addByte((value >> 16) & 0xFF);
  out.addByte((value >> 8) & 0xFF);
  out.addByte(value & 0xFF);
}

void _writeUint16LE(BytesBuilder out, int value) {
  out.addByte(value & 0xFF);
  out.addByte((value >> 8) & 0xFF);
}

void _writeUint32LE(BytesBuilder out, int value) {
  out.addByte(value & 0xFF);
  out.addByte((value >> 8) & 0xFF);
  out.addByte((value >> 16) & 0xFF);
  out.addByte((value >> 24) & 0xFF);
}

String _readFourCc(List<int> bytes, int offset) {
  for (var i = 0; i < 4; i++) {
    final byte = bytes[offset + i];
    if (byte < 0x20 || byte > 0x7E) {
      throw const FormatException('Invalid chunk identifier.');
    }
  }
  return String.fromCharCodes(bytes.sublist(offset, offset + 4));
}

double _parseExtended80(List<int> bytes, int offset) {
  final first = bytes[offset];
  final second = bytes[offset + 1];
  final negative = (first & 0x80) != 0;
  final exponent = ((first & 0x7F) << 8) | second;
  var mantissa = BigInt.zero;
  for (var i = 0; i < 8; i++) {
    mantissa = (mantissa << 8) | BigInt.from(bytes[offset + 2 + i]);
  }
  if (exponent == 0 && mantissa == BigInt.zero) return 0;
  if (exponent == 0x7FFF || exponent == 0) {
    throw const FormatException('Invalid AIFF extended sample rate.');
  }
  final shift = exponent - 16383 - 63;
  final magnitude = shift >= 0
      ? mantissa.toDouble() * math.pow(2, shift).toDouble()
      : mantissa.toDouble() / math.pow(2, -shift).toDouble();
  return negative ? -magnitude : magnitude;
}

Uint8List _encodeExtended80(int sampleRate) {
  final value = BigInt.from(sampleRate);
  final leadingBit = value.bitLength - 1;
  final exponent = 16383 + leadingBit;
  final mantissa = value << (63 - leadingBit);
  final out = Uint8List(10);
  out[0] = (exponent >> 8) & 0x7F;
  out[1] = exponent & 0xFF;
  for (var i = 0; i < 8; i++) {
    out[2 + i] = ((mantissa >> (8 * (7 - i))) & BigInt.from(0xFF)).toInt();
  }
  return out;
}

void _validatePcmAudio(PcmAudioData audio) {
  if (audio.sampleRate < 1 || audio.sampleRate > 384000) {
    throw ArgumentError('Sample rate must be between 1 and 384000 Hz.');
  }
  if (audio.channels < 1 || audio.channels > 8) {
    throw ArgumentError('Channel count must be between 1 and 8.');
  }
  if (audio.bitsPerSample != 8 &&
      audio.bitsPerSample != 16 &&
      audio.bitsPerSample != 24 &&
      audio.bitsPerSample != 32) {
    throw ArgumentError('Bit depth must be 8, 16, 24, or 32 bits.');
  }
  if (audio.pcmBytes.length > aiffWavMaxOutputBytes) {
    throw ArgumentError(
      'Audio data must be at most $aiffWavMaxOutputBytes bytes.',
    );
  }
  for (final byte in audio.pcmBytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('Audio bytes must be between 0 and 255.');
    }
  }
  if (audio.pcmBytes.length % audio.frameSize != 0) {
    throw FormatException(
      'Audio data length is not aligned to the sample frame size.',
    );
  }
}

PcmAudioData decodeWavToPcm(List<int> bytes) {
  _validateAiffWavBytes(bytes, label: 'WAV input');
  if (bytes.length < 12 ||
      _readFourCc(bytes, 0) != 'RIFF' ||
      _readFourCc(bytes, 8) != 'WAVE') {
    throw const FormatException('Input is not a RIFF/WAVE file.');
  }
  final riffSize = _readUint32LE(bytes, 4);
  if (riffSize < 4 || riffSize + 8 > bytes.length) {
    throw const FormatException('WAV RIFF size is invalid or truncated.');
  }
  int? fmtOffset;
  int? dataOffset;
  int? dataLength;
  var position = 12;
  while (position + 8 <= bytes.length) {
    final id = _readFourCc(bytes, position);
    final size = _readUint32LE(bytes, position + 4);
    final dataStart = position + 8;
    final dataEnd = dataStart + size;
    if (dataEnd > bytes.length) {
      throw const FormatException('WAV chunk extends past the end of file.');
    }
    if (id == 'fmt ' && fmtOffset == null) {
      if (size < 16) {
        throw const FormatException('WAV fmt chunk is too short.');
      }
      fmtOffset = dataStart;
    } else if (id == 'data' && dataOffset == null) {
      dataOffset = dataStart;
      dataLength = size;
    }
    position = dataEnd + (size.isOdd ? 1 : 0);
  }
  if (fmtOffset == null || dataOffset == null || dataLength == null) {
    throw const FormatException('WAV file is missing fmt or data chunks.');
  }
  final formatTag = _readUint16LE(bytes, fmtOffset);
  if (formatTag != 1) {
    throw const FormatException(
      'Only uncompressed PCM WAV audio is supported.',
    );
  }
  final channels = _readUint16LE(bytes, fmtOffset + 2);
  final sampleRate = _readUint32LE(bytes, fmtOffset + 4);
  final blockAlign = _readUint16LE(bytes, fmtOffset + 12);
  final bitsPerSample = _readUint16LE(bytes, fmtOffset + 14);
  if (bitsPerSample != 8 &&
      bitsPerSample != 16 &&
      bitsPerSample != 24 &&
      bitsPerSample != 32) {
    throw const FormatException('WAV bit depth must be 8, 16, 24, or 32 bits.');
  }
  if (channels < 1 || channels > 8 || sampleRate < 1 || sampleRate > 384000) {
    throw const FormatException(
      'Unsupported WAV channel count or sample rate.',
    );
  }
  final expectedBlockAlign = channels * (bitsPerSample ~/ 8);
  if (blockAlign != expectedBlockAlign) {
    throw const FormatException('WAV block alignment is inconsistent.');
  }
  if (dataLength % expectedBlockAlign != 0) {
    throw const FormatException('WAV data chunk is not frame-aligned.');
  }
  final pcm = Uint8List.fromList(
    bytes.sublist(dataOffset, dataOffset + dataLength),
  );
  return PcmAudioData(
    sampleRate: sampleRate,
    channels: channels,
    bitsPerSample: bitsPerSample,
    pcmBytes: pcm,
  );
}

PcmAudioData decodeAiffToPcm(List<int> bytes) {
  _validateAiffWavBytes(bytes, label: 'AIFF input');
  if (bytes.length < 12 ||
      _readFourCc(bytes, 0) != 'FORM' ||
      (_readFourCc(bytes, 8) != 'AIFF' && _readFourCc(bytes, 8) != 'AIFC')) {
    throw const FormatException('Input is not an AIFF or AIFF-C file.');
  }
  final formSize = _readUint32BE(bytes, 4);
  if (formSize < 4 || formSize + 8 > bytes.length) {
    throw const FormatException('AIFF FORM size is invalid or truncated.');
  }
  final isAifc = _readFourCc(bytes, 8) == 'AIFC';
  var bigEndian = true;
  var compressionChecked = !isAifc;
  int? channels;
  int? declaredFrames;
  int? bitsPerSample;
  int? sampleRate;
  int? soundOffset;
  int? soundLength;
  var position = 12;
  while (position + 8 <= bytes.length) {
    final id = _readFourCc(bytes, position);
    final size = _readUint32BE(bytes, position + 4);
    final dataStart = position + 8;
    final dataEnd = dataStart + size;
    if (dataEnd > bytes.length) {
      throw const FormatException('AIFF chunk extends past the end of file.');
    }
    if (id == 'COMM' && channels == null) {
      if (size < 18) {
        throw const FormatException('AIFF COMM chunk is too short.');
      }
      channels = _readUint16BE(bytes, dataStart);
      declaredFrames = _readUint32BE(bytes, dataStart + 2);
      bitsPerSample = _readUint16BE(bytes, dataStart + 6);
      sampleRate = _parseExtended80(bytes, dataStart + 8).round();
      if (isAifc) {
        if (size < 22) {
          throw const FormatException('AIFF-C COMM chunk is missing a codec.');
        }
        final compression = _readFourCc(bytes, dataStart + 18);
        if (compression == 'NONE' || compression == 'twos') {
          bigEndian = true;
        } else if (compression == 'sowt') {
          bigEndian = false;
        } else {
          throw FormatException(
            'Unsupported AIFF-C compression: $compression.',
          );
        }
        compressionChecked = true;
      }
    } else if (id == 'SSND' && soundOffset == null) {
      if (size < 8) {
        throw const FormatException('AIFF SSND chunk is too short.');
      }
      final offset = _readUint32BE(bytes, dataStart);
      final audioStart = dataStart + 8 + offset;
      if (audioStart > dataEnd) {
        throw const FormatException('AIFF SSND offset is out of range.');
      }
      soundOffset = audioStart;
      soundLength = dataEnd - audioStart;
    }
    position = dataEnd + (size.isOdd ? 1 : 0);
  }
  if (channels == null ||
      declaredFrames == null ||
      bitsPerSample == null ||
      sampleRate == null ||
      soundOffset == null ||
      soundLength == null) {
    throw const FormatException('AIFF file is missing COMM or SSND chunks.');
  }
  if (!compressionChecked) {
    throw const FormatException('AIFF-C compression type is missing.');
  }
  if (bitsPerSample != 8 &&
      bitsPerSample != 16 &&
      bitsPerSample != 24 &&
      bitsPerSample != 32) {
    throw const FormatException(
      'AIFF bit depth must be 8, 16, 24, or 32 bits.',
    );
  }
  if (channels < 1 || channels > 8 || sampleRate < 1 || sampleRate > 384000) {
    throw const FormatException(
      'Unsupported AIFF channel count or sample rate.',
    );
  }
  final bytesPerSample = bitsPerSample ~/ 8;
  final frameSize = channels * bytesPerSample;
  if (soundLength % frameSize != 0) {
    throw const FormatException('AIFF audio data is not frame-aligned.');
  }
  final actualFrames = soundLength ~/ frameSize;
  if (actualFrames != declaredFrames) {
    throw const FormatException(
      'AIFF sample frame count does not match audio data.',
    );
  }
  final source = bytes.sublist(soundOffset, soundOffset + soundLength);
  final pcm = Uint8List(soundLength);
  if (bitsPerSample == 8) {
    for (var i = 0; i < soundLength; i++) {
      pcm[i] = (source[i] + 128) & 0xFF;
    }
  } else if (bigEndian) {
    final sampleCount = soundLength ~/ bytesPerSample;
    for (var sample = 0; sample < sampleCount; sample++) {
      final base = sample * bytesPerSample;
      for (var byteIndex = 0; byteIndex < bytesPerSample; byteIndex++) {
        pcm[base + byteIndex] = source[base + bytesPerSample - 1 - byteIndex];
      }
    }
  } else {
    for (var i = 0; i < soundLength; i++) {
      pcm[i] = source[i];
    }
  }
  return PcmAudioData(
    sampleRate: sampleRate,
    channels: channels,
    bitsPerSample: bitsPerSample,
    pcmBytes: pcm,
  );
}

Uint8List encodeWavFromPcm(PcmAudioData audio) {
  _validatePcmAudio(audio);
  final data = audio.pcmBytes;
  final padding = data.length.isOdd ? 1 : 0;
  final blockAlign = audio.frameSize;
  final byteRate = audio.sampleRate * blockAlign;
  final out = BytesBuilder(copy: false);
  out.add(ascii.encode('RIFF'));
  _writeUint32LE(out, 36 + data.length + padding);
  out.add(ascii.encode('WAVEfmt '));
  _writeUint32LE(out, 16);
  _writeUint16LE(out, 1);
  _writeUint16LE(out, audio.channels);
  _writeUint32LE(out, audio.sampleRate);
  _writeUint32LE(out, byteRate);
  _writeUint16LE(out, blockAlign);
  _writeUint16LE(out, audio.bitsPerSample);
  out.add(ascii.encode('data'));
  _writeUint32LE(out, data.length);
  out.add(data);
  if (padding == 1) out.addByte(0);
  return out.toBytes();
}

Uint8List encodeAiffFromPcm(PcmAudioData audio) {
  _validatePcmAudio(audio);
  final data = audio.pcmBytes;
  final bytesPerSample = audio.bytesPerSample;
  final converted = Uint8List(data.length);
  if (audio.bitsPerSample == 8) {
    for (var i = 0; i < data.length; i++) {
      converted[i] = (data[i] - 128) & 0xFF;
    }
  } else {
    final sampleCount = data.length ~/ bytesPerSample;
    for (var sample = 0; sample < sampleCount; sample++) {
      final base = sample * bytesPerSample;
      for (var byteIndex = 0; byteIndex < bytesPerSample; byteIndex++) {
        converted[base + byteIndex] =
            data[base + bytesPerSample - 1 - byteIndex];
      }
    }
  }
  final padding = converted.length.isOdd ? 1 : 0;
  final out = BytesBuilder(copy: false);
  out.add(ascii.encode('FORM'));
  _writeUint32BE(out, 46 + converted.length + padding);
  out.add(ascii.encode('AIFF'));
  out.add(ascii.encode('COMM'));
  _writeUint32BE(out, 18);
  _writeUint16BE(out, audio.channels);
  _writeUint32BE(out, audio.frameCount);
  _writeUint16BE(out, audio.bitsPerSample);
  out.add(_encodeExtended80(audio.sampleRate));
  out.add(ascii.encode('SSND'));
  _writeUint32BE(out, 8 + converted.length);
  _writeUint32BE(out, 0);
  _writeUint32BE(out, 0);
  out.add(converted);
  if (padding == 1) out.addByte(0);
  return out.toBytes();
}

AudioConversionResult convertAiffWav(
  List<int> input, {
  required AiffWavFormat sourceFormat,
}) {
  switch (sourceFormat) {
    case AiffWavFormat.aiff:
      final audio = decodeAiffToPcm(input);
      final wav = encodeWavFromPcm(audio);
      return AudioConversionResult(
        sourceFormat: AiffWavFormat.aiff,
        targetFormat: AiffWavFormat.wav,
        audio: audio,
        bytes: wav,
      );
    case AiffWavFormat.wav:
      final audio = decodeWavToPcm(input);
      final aiff = encodeAiffFromPcm(audio);
      return AudioConversionResult(
        sourceFormat: AiffWavFormat.wav,
        targetFormat: AiffWavFormat.aiff,
        audio: audio,
        bytes: aiff,
      );
  }
}

String _cleanAudioBase64(String input) {
  var text = input.trim();
  if (text.toLowerCase().startsWith('data:')) {
    final comma = text.indexOf(',');
    if (comma > 0 &&
        text.substring(0, comma).toLowerCase().contains(';base64')) {
      text = text.substring(comma + 1);
    }
  }
  return text.replaceAll(RegExp(r'\s+'), '');
}

List<int> parseAudioBase64(
  String input, {
  int maxInputBytes = aiffWavMaxInputBytes,
}) {
  if (input.length > maxInputBytes * 2) {
    throw ArgumentError(
      'Base64 audio input is too long (maximum $maxInputBytes bytes).',
    );
  }
  final cleaned = _cleanAudioBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('Base64 audio input is required.');
  }
  List<int> bytes;
  try {
    bytes = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  if (bytes.length > maxInputBytes) {
    throw ArgumentError('Audio input must be at most $maxInputBytes bytes.');
  }
  return bytes;
}

const String _sampleAiffBase64 =
    'Rk9STQAAAPZBSUZGQ09NTQAAABIAAQAAAGQAEEAL+gAAAAAAAABTU05EAAAA0AAAAAAAAAAAAAAK'
    'lhPrGuYesh7eG2IUqguBAPv2WOzZ5Z3hgeD/5CjqnPOX/goIuBJeGdkeRR8cHEcWGQ1OAvH4Ou5v5rjh'
    '/uDQ41LpOPHQ/BUG0RC/GLEduB88HQ4XcQ8OBOP6JfAY5+zimeDA4pnn7PAY+iUE4w8OF3EdDh88HbgY'
    'sRC/BtH8FfHQ6TjjUuDQ4f7muO5v+DoC8Q1OFhkcRx8cHkUZ2RJeCLj+CvOX6pzkKOD/4YHlnezZ9lgA'
    '+wuBFKobYh7eHrIa5hPrCpY=';

const String _sampleWavBase64 =
    'UklGRuwAAABXQVZFZm10IBAAAAABAAEAQB8AAIA+AAACABAAZGF0YcgAAAAAAJYK6xPmGrIe3h5i'
    'G6oUgQv7AFj22eyd5YHh/+Ao5Jzql/MK/rgIXhLZGUUeHB9HHBkWTg3xAjr4b+645v7h0OBS4zjp0PEV'
    '/NEGvxCxGLgdPB8OHXEXDg/jBCX6GPDs55niwOCZ4uznGPAl+uMEDg9xFw4dPB+4HbEYvxDRBhX80PE4'
    '6VLj0OD+4bjmb+46+PECTg0ZFkccHB9FHtkZXhK4CAr+l/Oc6ijk/+CB4Z3l2exY9vsAgQuqFGIb3h6y'
    'HuYa6xOWCg==';

class AiffWavScreen extends StatefulWidget {
  const AiffWavScreen({super.key});

  @override
  State<AiffWavScreen> createState() => _AiffWavScreenState();
}

class _AiffWavScreenState extends State<AiffWavScreen> {
  final _aiffController = TextEditingController(text: _sampleAiffBase64);
  final _wavController = TextEditingController(text: _sampleWavBase64);
  AiffWavFormat _sourceFormat = AiffWavFormat.aiff;

  @override
  void dispose() {
    _aiffController.dispose();
    _wavController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final targetFormat = _sourceFormat == AiffWavFormat.aiff
        ? AiffWavFormat.wav
        : AiffWavFormat.aiff;
    final controller = _sourceFormat == AiffWavFormat.aiff
        ? _aiffController
        : _wavController;
    var output = '';
    var details = '';
    var error = '';
    try {
      final input = parseAudioBase64(controller.text);
      final result = convertAiffWav(input, sourceFormat: _sourceFormat);
      output = base64Encode(result.bytes);
      details =
          '${result.sourceFormat.label} → ${result.targetFormat.label} · '
          '${result.audio.summaryLabel} · '
          '${input.length} → ${result.bytes.length} byte(s)';
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final report = '$output\n$details';
    return Scaffold(
      appBar: AppBar(title: const Text('AIFF ↔ WAV Audio Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert uncompressed PCM audio between AIFF/AIFF-C and WAV '
            'offline, preserving sample rate, channels, and bit depth.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<AiffWavFormat>(
            segments: const [
              ButtonSegment(
                value: AiffWavFormat.aiff,
                label: Text('AIFF → WAV'),
                icon: Icon(Icons.arrow_forward),
              ),
              ButtonSegment(
                value: AiffWavFormat.wav,
                label: Text('WAV → AIFF'),
                icon: Icon(Icons.arrow_back),
              ),
            ],
            selected: {_sourceFormat},
            onSelectionChanged: (selection) {
              setState(() => _sourceFormat = selection.first);
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: controller,
            minLines: 4,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: '${_sourceFormat.label} Base64',
              helperText:
                  'Base64-encoded ${_sourceFormat.label} PCM audio data.',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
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
                          '${targetFormat.label} Base64',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    output,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 14,
                    ),
                  ),
                  if (details.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(details, style: theme.textTheme.bodySmall),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
