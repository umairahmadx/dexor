import 'dart:io';

import 'package:flutter/material.dart';

import '../core/audio_helpers.dart';
import '../core/tools/wav_tools.dart';

class WavMetronomeScreen extends StatefulWidget {
  const WavMetronomeScreen({super.key});

  @override
  State<WavMetronomeScreen> createState() => _WavMetronomeScreenState();
}

class _WavMetronomeScreenState extends State<WavMetronomeScreen> {
  final _bpmController = TextEditingController(text: '120');
  final _beatsController = TextEditingController(text: '4');
  final _durationController = TextEditingController(text: '10');
  final _sampleRateController = TextEditingController(text: '44100');
  final _accentController = TextEditingController(text: '1000');
  final _clickController = TextEditingController(text: '600');
  final _clickMsController = TextEditingController(text: '20');
  int _bitsPerSample = 16;
  int _channels = 1;
  File? _resultFile;
  bool _isProcessing = false;
  String _error = '';

  @override
  void dispose() {
    _bpmController.dispose();
    _beatsController.dispose();
    _durationController.dispose();
    _sampleRateController.dispose();
    _accentController.dispose();
    _clickController.dispose();
    _clickMsController.dispose();
    super.dispose();
  }

  double _parseDouble(TextEditingController controller, String label) {
    final value = double.tryParse(controller.text.trim());
    if (value == null) {
      throw FormatException('$label must be a number.');
    }
    return value;
  }

  int _parseInt(TextEditingController controller, String label) {
    final value = int.tryParse(controller.text.trim());
    if (value == null) {
      throw FormatException('$label must be a whole number.');
    }
    return value;
  }

  Future<void> _generateMetronome() async {
    final double bpm;
    final double duration;
    final double accentFrequency;
    final double clickFrequency;
    final double clickMs;
    final int beatsPerBar;
    final int sampleRate;
    try {
      bpm = _parseDouble(_bpmController, 'BPM');
      beatsPerBar = _parseInt(_beatsController, 'Beats per bar');
      duration = _parseDouble(_durationController, 'Duration');
      sampleRate = _parseInt(_sampleRateController, 'Sample rate');
      accentFrequency = _parseDouble(_accentController, 'Accent frequency');
      clickFrequency = _parseDouble(_clickController, 'Click frequency');
      clickMs = _parseDouble(_clickMsController, 'Click length');
    } on FormatException catch (exception) {
      setState(() => _error = exception.message);
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final output = generateMetronomeWav(
        bpm: bpm,
        beatsPerBar: beatsPerBar,
        durationSeconds: duration,
        sampleRate: sampleRate,
        channels: _channels,
        bitsPerSample: _bitsPerSample,
        accentFrequency: accentFrequency,
        clickFrequency: clickFrequency,
        clickMilliseconds: clickMs,
      );
      final result = await saveAudioOutput(
        output,
        'metronome',
        extension: 'wav',
      );
      if (!mounted) return;
      setState(() => _resultFile = result);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Saved: ${result.path}')));
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = '${error.message}');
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
      appBar: AppBar(title: const Text('WAV Metronome Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate a downloadable WAV metronome click track with accented '
            'downbeats, configurable tempo, time signature, and tone.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _bpmController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'BPM',
                    helperText: '20–300.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _beatsController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Beats per bar',
                    helperText: '1–16.',
                    border: OutlineInputBorder(),
                    isDense: true,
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
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Duration (seconds)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _sampleRateController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Sample rate',
                    helperText: 'Hz.',
                    border: OutlineInputBorder(),
                    isDense: true,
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
                  controller: _accentController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Accent frequency',
                    helperText: 'Hz.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _clickController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Click frequency',
                    helperText: 'Hz.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _clickMsController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Click length',
                    helperText: 'ms.',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: _bitsPerSample,
                  decoration: const InputDecoration(
                    labelText: 'Bit depth',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(value: 8, child: Text('8-bit')),
                    DropdownMenuItem(value: 16, child: Text('16-bit')),
                    DropdownMenuItem(value: 24, child: Text('24-bit')),
                    DropdownMenuItem(value: 32, child: Text('32-bit')),
                  ],
                  onChanged: (value) =>
                      setState(() => _bitsPerSample = value ?? 16),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: _channels,
                  decoration: const InputDecoration(
                    labelText: 'Channels',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('Mono')),
                    DropdownMenuItem(value: 2, child: Text('Stereo')),
                  ],
                  onChanged: (value) => setState(() => _channels = value ?? 1),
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
            onPressed: _isProcessing ? null : _generateMetronome,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.music_note),
            label: const Text('Generate Metronome'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Metronome WAV', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
