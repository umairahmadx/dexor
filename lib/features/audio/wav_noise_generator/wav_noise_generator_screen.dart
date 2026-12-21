import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/audio_helpers.dart';
import '../core/tools/wav_tools.dart';

class WavNoiseGeneratorScreen extends StatefulWidget {
  const WavNoiseGeneratorScreen({super.key});

  @override
  State<WavNoiseGeneratorScreen> createState() =>
      _WavNoiseGeneratorScreenState();
}

class _WavNoiseGeneratorScreenState extends State<WavNoiseGeneratorScreen> {
  final _durationController = TextEditingController(text: '1');
  final _sampleRateController = TextEditingController(text: '44100');
  final _amplitudeController = TextEditingController(text: '0.5');
  final _seedController = TextEditingController(text: '1');
  int _bitsPerSample = 16;
  int _channels = 2;
  WavNoiseColor _color = WavNoiseColor.white;
  Uint8List? _output;
  File? _savedFile;
  String _error = '';
  bool _isGenerating = false;

  @override
  void dispose() {
    _durationController.dispose();
    _sampleRateController.dispose();
    _amplitudeController.dispose();
    _seedController.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final duration = double.tryParse(_durationController.text.trim());
    final sampleRate = int.tryParse(_sampleRateController.text.trim());
    final amplitude = double.tryParse(_amplitudeController.text.trim());
    final seed = int.tryParse(_seedController.text.trim());
    if (duration == null ||
        sampleRate == null ||
        amplitude == null ||
        seed == null) {
      setState(() => _error = 'Enter valid numeric values for all fields.');
      return;
    }
    setState(() {
      _isGenerating = true;
      _error = '';
    });
    try {
      final bytes = generateNoiseWav(
        durationSeconds: duration,
        sampleRate: sampleRate,
        channels: _channels,
        bitsPerSample: _bitsPerSample,
        color: _color,
        amplitude: amplitude,
        seed: seed,
      );
      final saved = await saveAudioOutput(bytes, 'noise', extension: 'wav');
      if (!mounted) return;
      setState(() {
        _output = bytes;
        _savedFile = saved;
      });
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = '${error.message}');
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final savedFile = _savedFile;
    return Scaffold(
      appBar: AppBar(title: const Text('WAV Noise Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Synthesize deterministic white, pink, or brown noise as a PCM '
            'WAV file for testing audio pipelines and masking sound.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _durationController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Duration (seconds)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _sampleRateController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Sample rate (Hz)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            isExpanded: true,
            initialValue: _bitsPerSample,
            decoration: const InputDecoration(
              labelText: 'Bit depth',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 8, child: Text('8-bit')),
              DropdownMenuItem(value: 16, child: Text('16-bit')),
              DropdownMenuItem(value: 24, child: Text('24-bit')),
              DropdownMenuItem(value: 32, child: Text('32-bit')),
            ],
            onChanged: (value) => setState(() => _bitsPerSample = value ?? 16),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            isExpanded: true,
            initialValue: _channels,
            decoration: const InputDecoration(
              labelText: 'Channels',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 1, child: Text('Mono')),
              DropdownMenuItem(value: 2, child: Text('Stereo')),
            ],
            onChanged: (value) => setState(() => _channels = value ?? 2),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<WavNoiseColor>(
            isExpanded: true,
            initialValue: _color,
            decoration: const InputDecoration(
              labelText: 'Noise color',
              border: OutlineInputBorder(),
            ),
            items: WavNoiseColor.values
                .map(
                  (value) =>
                      DropdownMenuItem(value: value, child: Text(value.label)),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => _color = value ?? WavNoiseColor.white),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amplitudeController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Amplitude',
              helperText: '0.0 to 1.0',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _seedController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Seed',
              helperText: 'Same seed and settings produce identical audio.',
              border: OutlineInputBorder(),
            ),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isGenerating ? null : _generate,
            icon: _isGenerating
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.graphic_eq),
            label: const Text('Generate Noise'),
          ),
          if (_output != null && savedFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Generated noise WAV', file: savedFile),
          ],
        ],
      ),
    );
  }
}
