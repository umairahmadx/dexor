import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/wav_tools.dart';

class WavStutterScreen extends StatefulWidget {
  const WavStutterScreen({super.key});

  @override
  State<WavStutterScreen> createState() => _WavStutterScreenState();
}

class _WavStutterScreenState extends State<WavStutterScreen> {
  File? _selectedFile;
  WavInfo? _info;
  File? _resultFile;
  double _sliceMs = 100;
  int _repeats = 2;
  bool _isLoading = false;
  bool _isProcessing = false;
  String _error = '';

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

  Future<void> _applyStutter() async {
    final file = _selectedFile;
    if (file == null) return;
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final output = applyWavStutter(
        bytes,
        sliceMs: _sliceMs,
        repeats: _repeats,
      );
      final result = await saveAudioOutput(output, 'stutter', extension: 'wav');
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
    final sliceLabel = _sliceMs.round();
    return Scaffold(
      appBar: AppBar(title: const Text('WAV Stutter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Create a rhythmic stutter effect by repeating each short slice of '
            'WAV audio a set number of times, extending the total duration.',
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
          Text(
            'Slice length: $sliceLabel ms',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _sliceMs,
            min: 20,
            max: 500,
            divisions: 48,
            label: '$sliceLabel ms',
            onChanged: (value) => setState(() => _sliceMs = value),
          ),
          Text(
            'Repeats per slice: $_repeats',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _repeats.toDouble(),
            min: 2,
            max: 8,
            divisions: 6,
            label: '$_repeats',
            onChanged: (value) =>
                setState(() => _repeats = value.round().clamp(2, 8)),
          ),
          Text(
            'Output duration is multiplied by the repeat count.',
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
                : _applyStutter,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.repeat),
            label: const Text('Apply Stutter'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Stuttered WAV', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
