import 'dart:io';

import 'package:flutter/material.dart';

import '../core/audio_helpers.dart';
import '../core/tools/wav_tools.dart';

class WavToneGeneratorScreen extends StatefulWidget {
  const WavToneGeneratorScreen({super.key});

  @override
  State<WavToneGeneratorScreen> createState() => _WavToneGeneratorScreenState();
}

class _WavToneGeneratorScreenState extends State<WavToneGeneratorScreen> {
  final _frequencyController = TextEditingController(text: '440');
  final _durationController = TextEditingController(text: '1.0');
  final _sampleRateController = TextEditingController(text: '44100');
  final _amplitudeController = TextEditingController(text: '0.5');
  WavToneWaveform _waveform = WavToneWaveform.sine;
  int _channels = 1;
  int _bitsPerSample = 16;
  bool _isProcessing = false;
  String _error = '';
  File? _resultFile;

  @override
  void dispose() {
    _frequencyController.dispose();
    _durationController.dispose();
    _sampleRateController.dispose();
    _amplitudeController.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final frequency = double.tryParse(_frequencyController.text.trim());
    final duration = double.tryParse(_durationController.text.trim());
    final sampleRate = int.tryParse(_sampleRateController.text.trim());
    final amplitude = double.tryParse(_amplitudeController.text.trim());
    if (frequency == null ||
        duration == null ||
        sampleRate == null ||
        amplitude == null) {
      setState(() => _error = 'Enter valid numeric tone settings.');
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final output = generateToneWav(
        frequency: frequency,
        durationSeconds: duration,
        sampleRate: sampleRate,
        channels: _channels,
        bitsPerSample: _bitsPerSample,
        waveform: _waveform,
        amplitude: amplitude,
      );
      final result = await saveAudioOutput(output, 'tone', extension: 'wav');
      if (!mounted) return;
      setState(() => _resultFile = result);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Saved: ${result.path}')));
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = '${error.message}');
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('WAV Tone Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate sine, square, triangle, or sawtooth test tones as PCM '
            'WAV files with configurable frequency, duration, and format.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _frequencyController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) {
                    if (_error.isNotEmpty) setState(() => _error = '');
                  },
                  decoration: const InputDecoration(
                    labelText: 'Frequency (Hz)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _durationController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) {
                    if (_error.isNotEmpty) setState(() => _error = '');
                  },
                  decoration: const InputDecoration(
                    labelText: 'Duration (seconds)',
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
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<WavToneWaveform>(
                  initialValue: _waveform,
                  decoration: const InputDecoration(
                    labelText: 'Waveform',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final waveform in WavToneWaveform.values)
                      DropdownMenuItem(
                        value: waveform,
                        child: Text(waveform.label),
                      ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _waveform = value ?? WavToneWaveform.sine;
                      _error = '';
                    });
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _channels,
                  decoration: const InputDecoration(
                    labelText: 'Channels',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('Mono')),
                    DropdownMenuItem(value: 2, child: Text('Stereo')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _channels = value ?? 1;
                      _error = '';
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            initialValue: _bitsPerSample,
            decoration: const InputDecoration(
              labelText: 'Bit depth',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 8, child: Text('8-bit PCM')),
              DropdownMenuItem(value: 16, child: Text('16-bit PCM')),
              DropdownMenuItem(value: 24, child: Text('24-bit PCM')),
              DropdownMenuItem(value: 32, child: Text('32-bit PCM')),
            ],
            onChanged: (value) {
              setState(() {
                _bitsPerSample = value ?? 16;
                _error = '';
              });
            },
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
            onPressed: _isProcessing ? null : _generate,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.graphic_eq),
            label: const Text('Generate tone'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Generated tone', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
