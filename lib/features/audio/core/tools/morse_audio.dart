import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

const _morseAudioCodes = <String, String>{
  'A': '.-',
  'B': '-...',
  'C': '-.-.',
  'D': '-..',
  'E': '.',
  'F': '..-.',
  'G': '--.',
  'H': '....',
  'I': '..',
  'J': '.---',
  'K': '-.-',
  'L': '.-..',
  'M': '--',
  'N': '-.',
  'O': '---',
  'P': '.--.',
  'Q': '--.-',
  'R': '.-.',
  'S': '...',
  'T': '-',
  'U': '..-',
  'V': '...-',
  'W': '.--',
  'X': '-..-',
  'Y': '-.--',
  'Z': '--..',
  '0': '-----',
  '1': '.----',
  '2': '..---',
  '3': '...--',
  '4': '....-',
  '5': '.....',
  '6': '-....',
  '7': '--...',
  '8': '---..',
  '9': '----.',
  '.': '.-.-.-',
  ',': '--..--',
  '?': '..--..',
  "'": '.----.',
  '!': '-.-.--',
  '/': '-..-.',
  '(': '-.--.',
  ')': '-.--.-',
  '&': '.-...',
  ':': '---...',
  ';': '-.-.-.',
  '=': '-...-',
  '+': '.-.-.',
  '-': '-....-',
  '_': '..--.-',
  '"': '.-..-.',
  r'$': '...-..-',
  '@': '.--.-.',
};

void _addUint16(BytesBuilder builder, int value) {
  builder.add([value & 0xFF, (value >> 8) & 0xFF]);
}

void _addUint32(BytesBuilder builder, int value) {
  builder.add([
    value & 0xFF,
    (value >> 8) & 0xFF,
    (value >> 16) & 0xFF,
    (value >> 24) & 0xFF,
  ]);
}

/// Generates a mono 16-bit PCM WAV of Morse code tones for [text].
Uint8List generateMorseWav(
  String text, {
  int wpm = 20,
  double frequency = 700,
  int sampleRate = 8000,
  double amplitude = 0.5,
}) {
  if (text.length > 1000) {
    throw ArgumentError('Text must be at most 1000 characters.');
  }
  final normalized = text.trim().toUpperCase();
  if (normalized.isEmpty) {
    throw ArgumentError('Enter text to encode as Morse audio.');
  }
  if (wpm < 5 || wpm > 60) {
    throw ArgumentError('Speed must be between 5 and 60 WPM.');
  }
  if (sampleRate < 8000 || sampleRate > 48000) {
    throw ArgumentError('Sample rate must be between 8000 and 48000 Hz.');
  }
  if (!frequency.isFinite || frequency <= 0 || frequency >= sampleRate / 2) {
    throw ArgumentError('Tone frequency must be below half the sample rate.');
  }
  if (!amplitude.isFinite || amplitude < 0.05 || amplitude > 1) {
    throw ArgumentError('Amplitude must be between 0.05 and 1.');
  }
  final words = normalized
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList();
  final segments = <({bool tone, int units})>[];
  for (var wordIndex = 0; wordIndex < words.length; wordIndex++) {
    if (wordIndex > 0) segments.add((tone: false, units: 7));
    final word = words[wordIndex];
    final letters = <String>[];
    for (final rune in word.runes) {
      final char = String.fromCharCode(rune);
      final code = _morseAudioCodes[char];
      if (code == null) {
        throw FormatException('Unsupported Morse character "$char".');
      }
      letters.add(code);
    }
    for (var letterIndex = 0; letterIndex < letters.length; letterIndex++) {
      if (letterIndex > 0) segments.add((tone: false, units: 3));
      final code = letters[letterIndex];
      for (var symbolIndex = 0; symbolIndex < code.length; symbolIndex++) {
        if (symbolIndex > 0) segments.add((tone: false, units: 1));
        segments.add((tone: true, units: code[symbolIndex] == '.' ? 1 : 3));
      }
    }
  }
  final unitSamples = math.max(1, (sampleRate * 1.2 / wpm).round());
  var totalUnits = 0;
  for (final segment in segments) {
    totalUnits += segment.units;
  }
  final durationSeconds = totalUnits * 1.2 / wpm;
  if (durationSeconds > 300) {
    throw ArgumentError('Generated Morse audio would exceed 300 seconds.');
  }
  final totalSamples = totalUnits * unitSamples;
  final data = Uint8List(totalSamples * 2);
  final view = ByteData.sublistView(data);
  final rampSamples = math.min((sampleRate * 0.005).round(), unitSamples ~/ 4);
  var frameIndex = 0;
  for (final segment in segments) {
    final segmentSamples = segment.units * unitSamples;
    if (!segment.tone) {
      frameIndex += segmentSamples;
      continue;
    }
    for (var index = 0; index < segmentSamples; index++) {
      var gain = 1.0;
      if (rampSamples > 0 && index < rampSamples) {
        gain = index / rampSamples;
      } else if (rampSamples > 0 && index >= segmentSamples - rampSamples) {
        gain = (segmentSamples - 1 - index) / rampSamples;
      }
      if (gain < 0) gain = 0;
      final seconds = frameIndex / sampleRate;
      final value =
          amplitude * math.sin(2 * math.pi * frequency * seconds) * gain;
      final sample = (value.clamp(-1.0, 1.0) * 32767).round();
      view.setInt16(frameIndex * 2, sample, Endian.little);
      frameIndex++;
    }
  }
  final header = BytesBuilder(copy: false);
  header.add(ascii.encode('RIFF'));
  _addUint32(header, 36 + data.length);
  header.add(ascii.encode('WAVE'));
  header.add(ascii.encode('fmt '));
  _addUint32(header, 16);
  _addUint16(header, 1);
  _addUint16(header, 1);
  _addUint32(header, sampleRate);
  _addUint32(header, sampleRate * 2);
  _addUint16(header, 2);
  _addUint16(header, 16);
  header.add(ascii.encode('data'));
  _addUint32(header, data.length);
  header.add(data);
  return header.toBytes();
}
