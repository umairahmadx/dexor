import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/audio_helpers.dart';

/// The low-group and high-group frequencies for a DTMF key.
class DtmfFrequencies {
  const DtmfFrequencies(this.low, this.high);

  final int low;
  final int high;
}

const Map<String, DtmfFrequencies> dtmfFrequencies = {
  '1': DtmfFrequencies(697, 1209),
  '2': DtmfFrequencies(697, 1336),
  '3': DtmfFrequencies(697, 1477),
  'A': DtmfFrequencies(697, 1633),
  '4': DtmfFrequencies(770, 1209),
  '5': DtmfFrequencies(770, 1336),
  '6': DtmfFrequencies(770, 1477),
  'B': DtmfFrequencies(770, 1633),
  '7': DtmfFrequencies(852, 1209),
  '8': DtmfFrequencies(852, 1336),
  '9': DtmfFrequencies(852, 1477),
  'C': DtmfFrequencies(852, 1633),
  '*': DtmfFrequencies(941, 1209),
  '0': DtmfFrequencies(941, 1336),
  '#': DtmfFrequencies(941, 1477),
  'D': DtmfFrequencies(941, 1633),
};

String _normalizeDtmfDigits(String input) {
  final cleaned = input.trim().toUpperCase();
  if (cleaned.isEmpty) {
    throw const FormatException('DTMF digits are required.');
  }
  if (cleaned.length > 200) {
    throw const FormatException('DTMF input must be at most 200 characters.');
  }
  for (var index = 0; index < cleaned.length; index++) {
    final character = cleaned[index];
    if (!dtmfFrequencies.containsKey(character)) {
      throw FormatException('Unsupported DTMF character: $character');
    }
  }
  return cleaned;
}

/// Generates a 16-bit mono PCM WAV file containing DTMF tones for [digits].
Uint8List generateDtmfWav(
  String digits, {
  int toneMs = 120,
  int gapMs = 50,
  int sampleRate = 8000,
  double amplitude = 0.5,
}) {
  final cleaned = _normalizeDtmfDigits(digits);
  if (toneMs < 10 || toneMs > 5000) {
    throw ArgumentError('Tone duration must be between 10 and 5000 ms.');
  }
  if (gapMs < 0 || gapMs > 5000) {
    throw ArgumentError('Gap duration must be between 0 and 5000 ms.');
  }
  if (sampleRate < 4000 || sampleRate > 48000) {
    throw ArgumentError('Sample rate must be between 4000 and 48000 Hz.');
  }
  if (!amplitude.isFinite || amplitude <= 0 || amplitude > 1) {
    throw ArgumentError('Amplitude must be greater than 0 and at most 1.');
  }
  final toneSamples = (sampleRate * toneMs / 1000).round();
  final gapSamples = (sampleRate * gapMs / 1000).round();
  final totalSamples =
      cleaned.length * toneSamples + (cleaned.length - 1) * gapSamples;
  final dataBytes = totalSamples * 2;
  final bytes = Uint8List(44 + dataBytes);
  final view = ByteData.sublistView(bytes);
  void writeAscii(int offset, String text) {
    for (var index = 0; index < text.length; index++) {
      bytes[offset + index] = text.codeUnitAt(index);
    }
  }

  writeAscii(0, 'RIFF');
  view.setUint32(4, 36 + dataBytes, Endian.little);
  writeAscii(8, 'WAVE');
  writeAscii(12, 'fmt ');
  view.setUint32(16, 16, Endian.little);
  view.setUint16(20, 1, Endian.little);
  view.setUint16(22, 1, Endian.little);
  view.setUint32(24, sampleRate, Endian.little);
  view.setUint32(28, sampleRate * 2, Endian.little);
  view.setUint16(32, 2, Endian.little);
  view.setUint16(34, 16, Endian.little);
  writeAscii(36, 'data');
  view.setUint32(40, dataBytes, Endian.little);

  var sampleIndex = 0;
  for (var digitIndex = 0; digitIndex < cleaned.length; digitIndex++) {
    final frequencies = dtmfFrequencies[cleaned[digitIndex]]!;
    for (var index = 0; index < toneSamples; index++) {
      final time = index / sampleRate;
      final value =
          (math.sin(2 * math.pi * frequencies.low * time) +
              math.sin(2 * math.pi * frequencies.high * time)) *
          (amplitude * 0.5);
      final sample = (value * 32767).round().clamp(-32768, 32767).toInt();
      view.setInt16(44 + sampleIndex * 2, sample, Endian.little);
      sampleIndex++;
    }
    if (digitIndex != cleaned.length - 1) {
      sampleIndex += gapSamples;
    }
  }
  return bytes;
}

class DtmfGeneratorScreen extends StatefulWidget {
  const DtmfGeneratorScreen({super.key});

  @override
  State<DtmfGeneratorScreen> createState() => _DtmfGeneratorScreenState();
}

class _DtmfGeneratorScreenState extends State<DtmfGeneratorScreen> {
  final _digitsController = TextEditingController(text: '5551234');
  final _toneController = TextEditingController(text: '120');
  final _gapController = TextEditingController(text: '50');
  final _sampleRateController = TextEditingController(text: '8000');
  final _amplitudeController = TextEditingController(text: '0.5');
  bool _isProcessing = false;
  String _error = '';
  File? _resultFile;

  @override
  void dispose() {
    _digitsController.dispose();
    _toneController.dispose();
    _gapController.dispose();
    _sampleRateController.dispose();
    _amplitudeController.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final toneMs = int.tryParse(_toneController.text.trim());
    final gapMs = int.tryParse(_gapController.text.trim());
    final sampleRate = int.tryParse(_sampleRateController.text.trim());
    final amplitude = double.tryParse(_amplitudeController.text.trim());
    if (toneMs == null ||
        gapMs == null ||
        sampleRate == null ||
        amplitude == null) {
      setState(() => _error = 'Enter valid numeric DTMF settings.');
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final output = generateDtmfWav(
        _digitsController.text,
        toneMs: toneMs,
        gapMs: gapMs,
        sampleRate: sampleRate,
        amplitude: amplitude,
      );
      final result = await saveAudioOutput(output, 'dtmf', extension: 'wav');
      if (!mounted) return;
      setState(() => _resultFile = result);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Saved: ${result.path}')));
    } on FormatException catch (caught) {
      if (mounted) setState(() => _error = caught.message);
    } on ArgumentError catch (caught) {
      if (mounted) setState(() => _error = '${caught.message}');
    } catch (caught) {
      if (mounted) setState(() => _error = 'Error: $caught');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('DTMF Tone Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate dual-tone multi-frequency keypad tones as a mono PCM '
            'WAV file for telephony and IVR testing.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _digitsController,
            onChanged: (_) {
              if (_error.isNotEmpty) setState(() => _error = '');
            },
            decoration: const InputDecoration(
              labelText: 'Digits (0-9, *, #, A-D)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _toneController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) {
                    if (_error.isNotEmpty) setState(() => _error = '');
                  },
                  decoration: const InputDecoration(
                    labelText: 'Tone duration (ms)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _gapController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) {
                    if (_error.isNotEmpty) setState(() => _error = '');
                  },
                  decoration: const InputDecoration(
                    labelText: 'Gap duration (ms)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _sampleRateController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) {
                    if (_error.isNotEmpty) setState(() => _error = '');
                  },
                  decoration: const InputDecoration(
                    labelText: 'Sample rate (Hz)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _amplitudeController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) {
                    if (_error.isNotEmpty) setState(() => _error = '');
                  },
                  decoration: const InputDecoration(
                    labelText: 'Amplitude (0–1)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isProcessing ? null : _generate,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.graphic_eq),
            label: const Text('Generate DTMF'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Generated DTMF WAV', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
