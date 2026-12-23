import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/wav_tools.dart';

class WavNotchFilterScreen extends StatefulWidget {
  const WavNotchFilterScreen({super.key});

  @override
  State<WavNotchFilterScreen> createState() => _WavNotchFilterScreenState();
}

class _WavNotchFilterScreenState extends State<WavNotchFilterScreen> {
  final _frequencyController = TextEditingController(text: '1000');
  File? _selectedFile;
  WavInfo? _info;
  File? _resultFile;
  double _q = 10;
  bool _isLoading = false;
  bool _isProcessing = false;
  String _error = '';

  @override
  void dispose() {
    _frequencyController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final file = await FileService.pickWav();
    if (file == null) return;
    setState(() {
      _isLoading = true;
      _error = '';
      _resultFile = null;
    });
    try {
      final info = inspectWav(await file.readAsBytes());
      if (!mounted) return;
      setState(() {
        _selectedFile = file;
        _info = info;
      });
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _setFrequency(String value) {
    _frequencyController.text = value;
    setState(() => _error = '');
  }

  Future<void> _applyNotch() async {
    final file = _selectedFile;
    if (file == null) return;
    final frequency = double.tryParse(_frequencyController.text.trim());
    if (frequency == null) {
      setState(() => _error = 'Enter a valid frequency in Hz.');
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final output = applyWavNotchFilter(bytes, frequencyHz: frequency, q: _q);
      final result = await saveAudioOutput(output, 'notch', extension: 'wav');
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = _info;
    final qLabel = _q.toStringAsFixed(1);
    return Scaffold(
      appBar: AppBar(title: const Text('WAV Notch Filter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Remove a narrow frequency band with a biquad notch filter—useful '
            'for cutting 50/60 Hz hum or feedback tones from WAV audio.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          if (_selectedFile != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Selected WAV', style: theme.textTheme.labelMedium),
                    Text(_selectedFile!.path.split(RegExp(r'[\\/]')).last),
                    if (info != null) ...[
                      const SizedBox(height: 6),
                      Text('Duration: ${info.durationLabel}'),
                      Text(
                        '${info.formatLabel} · ${info.sampleRate} Hz · '
                        '${info.channelLabel} · ${info.bitrateLabel}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isLoading ? null : _pickFile,
            icon: _isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.graphic_eq),
            label: Text(_selectedFile == null ? 'Pick WAV' : 'Change WAV'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _frequencyController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) {
              if (_error.isNotEmpty) setState(() => _error = '');
            },
            decoration: const InputDecoration(
              labelText: 'Frequency (Hz)',
              helperText: 'Center frequency of the band to attenuate.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                label: const Text('50 Hz hum'),
                onPressed: () => _setFrequency('50'),
              ),
              ActionChip(
                label: const Text('60 Hz hum'),
                onPressed: () => _setFrequency('60'),
              ),
              ActionChip(
                label: const Text('1 kHz'),
                onPressed: () => _setFrequency('1000'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text('Q: $qLabel', style: theme.textTheme.labelLarge),
          Slider(
            value: _q,
            min: 0.5,
            max: 30,
            divisions: 59,
            label: qLabel,
            onChanged: (value) => setState(() => _q = value),
          ),
          Text(
            'Higher Q narrows the notch; lower Q removes a wider band.',
            style: theme.textTheme.bodySmall,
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
            onPressed: _isProcessing || _selectedFile == null
                ? null
                : _applyNotch,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.tune),
            label: const Text('Apply Notch'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Filtered WAV', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
