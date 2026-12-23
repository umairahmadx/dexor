import 'dart:io';

import 'package:flutter/material.dart';

import '../core/audio_helpers.dart';
import '../core/tools/morse_audio.dart';

class MorseAudioScreen extends StatefulWidget {
  const MorseAudioScreen({super.key});

  @override
  State<MorseAudioScreen> createState() => _MorseAudioScreenState();
}

class _MorseAudioScreenState extends State<MorseAudioScreen> {
  final _textController = TextEditingController(text: 'SOS');
  int _wpm = 20;
  double _frequency = 700;
  int _sampleRate = 8000;
  double _amplitude = 0.6;
  bool _isProcessing = false;
  String _error = '';

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final bytes = generateMorseWav(
        _textController.text,
        wpm: _wpm,
        frequency: _frequency,
        sampleRate: _sampleRate,
        amplitude: _amplitude,
      );
      final result = await saveAudioOutput(bytes, 'morse', extension: 'wav');
      if (!mounted) return;
      setState(() => _resultFile = result);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Saved: ${result.path}')));
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = '${error.message}');
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  File? _resultFile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final frequencyLabel = _frequency.round();
    final amplitudeLabel = (_amplitude * 100).round();
    return Scaffold(
      appBar: AppBar(title: const Text('Morse Audio Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Turn text into audible Morse code—dots and dashes timed at the '
            'chosen WPM and tone frequency, saved as a mono 16-bit WAV.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _textController,
            minLines: 2,
            maxLines: 5,
            onChanged: (_) {
              if (_error.isNotEmpty) setState(() => _error = '');
            },
            decoration: const InputDecoration(
              labelText: 'Text',
              helperText: 'Letters, digits, and common punctuation.',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Text('WPM: $_wpm', style: theme.textTheme.labelLarge),
          Slider(
            value: _wpm.toDouble(),
            min: 5,
            max: 60,
            divisions: 55,
            label: '$_wpm WPM',
            onChanged: (value) =>
                setState(() => _wpm = value.round().clamp(5, 60)),
          ),
          Text(
            'Tone frequency: $frequencyLabel Hz',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _frequency,
            min: 300,
            max: 1500,
            divisions: 24,
            label: '$frequencyLabel Hz',
            onChanged: (value) => setState(() => _frequency = value),
          ),
          DropdownButtonFormField<int>(
            isExpanded: true,
            initialValue: _sampleRate,
            decoration: const InputDecoration(
              labelText: 'Sample rate',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 8000, child: Text('8000 Hz')),
              DropdownMenuItem(value: 16000, child: Text('16000 Hz')),
              DropdownMenuItem(value: 22050, child: Text('22050 Hz')),
              DropdownMenuItem(value: 44100, child: Text('44100 Hz')),
            ],
            onChanged: (value) => setState(() {
              _sampleRate = value ?? 8000;
            }),
          ),
          const SizedBox(height: 12),
          Text(
            'Amplitude: $amplitudeLabel%',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _amplitude,
            min: 0.1,
            max: 1,
            divisions: 18,
            label: '$amplitudeLabel%',
            onChanged: (value) => setState(() => _amplitude = value),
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
                : const Icon(Icons.music_note),
            label: const Text('Generate Morse WAV'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Morse WAV', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
