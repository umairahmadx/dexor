import 'dart:io';

import 'package:flutter/material.dart';

import '../core/audio_helpers.dart';
import '../core/tools/wav_tools.dart';

class WavSweepScreen extends StatefulWidget {
  const WavSweepScreen({super.key});

  @override
  State<WavSweepScreen> createState() => _WavSweepScreenState();
}

class _WavSweepScreenState extends State<WavSweepScreen> {
  final _startController = TextEditingController(text: '20');
  final _endController = TextEditingController(text: '20000');
  final _durationController = TextEditingController(text: '2.0');
  final _sampleRateController = TextEditingController(text: '44100');
  final _amplitudeController = TextEditingController(text: '0.5');
  String _sweepType = 'logarithmic';
  int _channels = 1;
  int _bitsPerSample = 16;
  bool _isProcessing = false;
  String _error = '';
  File? _resultFile;

  @override
  void dispose() {
    _startController.dispose();
    _endController.dispose();
    _durationController.dispose();
    _sampleRateController.dispose();
    _amplitudeController.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final start = double.tryParse(_startController.text.trim());
    final end = double.tryParse(_endController.text.trim());
    final duration = double.tryParse(_durationController.text.trim());
    final sampleRate = int.tryParse(_sampleRateController.text.trim());
    final amplitude = double.tryParse(_amplitudeController.text.trim());
    if (start == null ||
        end == null ||
        duration == null ||
        sampleRate == null ||
        amplitude == null) {
      setState(() => _error = 'Enter valid numeric sweep settings.');
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final output = generateSweepWav(
        startFrequency: start,
        endFrequency: end,
        durationSeconds: duration,
        sampleRate: sampleRate,
        channels: _channels,
        bitsPerSample: _bitsPerSample,
        amplitude: amplitude,
        logarithmic: _sweepType == 'logarithmic',
      );
      final result = await saveAudioOutput(output, 'sweep', extension: 'wav');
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
      appBar: AppBar(title: const Text('WAV Frequency Sweep')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate a linear or logarithmic sine sweep test tone between two '
            'frequencies as a PCM WAV file.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _startController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) {
                    if (_error.isNotEmpty) setState(() => _error = '');
                  },
                  decoration: const InputDecoration(
                    labelText: 'Start frequency (Hz)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _endController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) {
                    if (_error.isNotEmpty) setState(() => _error = '');
                  },
                  decoration: const InputDecoration(
                    labelText: 'End frequency (Hz)',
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
              const SizedBox(width: 12),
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
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amplitudeController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) {
              if (_error.isNotEmpty) setState(() => _error = '');
            },
            decoration: const InputDecoration(
              labelText: 'Amplitude (0–1)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _sweepType,
                  decoration: const InputDecoration(
                    labelText: 'Sweep type',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'logarithmic',
                      child: Text('Logarithmic'),
                    ),
                    DropdownMenuItem(value: 'linear', child: Text('Linear')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _sweepType = value ?? 'logarithmic';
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
                : const Icon(Icons.trending_up),
            label: const Text('Generate Sweep'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Generated sweep WAV', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
