import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/wav_tools.dart';

class WavDeEsserScreen extends StatefulWidget {
  const WavDeEsserScreen({super.key});

  @override
  State<WavDeEsserScreen> createState() => _WavDeEsserScreenState();
}

class _WavDeEsserScreenState extends State<WavDeEsserScreen> {
  File? _selectedFile;
  WavInfo? _info;
  File? _resultFile;
  double _threshold = -24;
  double _ratio = 4;
  double _frequency = 6000;
  double _release = 60;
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

  Future<void> _applyDeEsser() async {
    final file = _selectedFile;
    if (file == null) return;
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final output = applyWavDeEsser(
        bytes,
        thresholdDb: _threshold,
        ratio: _ratio,
        frequencyHz: _frequency,
        releaseMs: _release,
      );
      final result = await saveAudioOutput(output, 'deessed', extension: 'wav');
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
    final thresholdLabel = _threshold.round();
    final ratioLabel = _ratio.toStringAsFixed(1);
    final frequencyLabel = _frequency.round();
    final releaseLabel = _release.round();
    return Scaffold(
      appBar: AppBar(title: const Text('WAV De-esser')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Tame harsh sibilance by detecting high-frequency energy above a '
            'threshold and dynamically reducing gain like a studio de-esser.',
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
            'Threshold: $thresholdLabel dB',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _threshold,
            min: -60,
            max: 0,
            divisions: 60,
            label: '$thresholdLabel dB',
            onChanged: (value) => setState(() => _threshold = value),
          ),
          Text(
            'Detection frequency: $frequencyLabel Hz',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _frequency,
            min: 2000,
            max: 12000,
            divisions: 20,
            label: '$frequencyLabel Hz',
            onChanged: (value) => setState(() => _frequency = value),
          ),
          Text('Ratio: $ratioLabel:1', style: theme.textTheme.labelLarge),
          Slider(
            value: _ratio,
            min: 1,
            max: 10,
            divisions: 18,
            label: '$ratioLabel:1',
            onChanged: (value) => setState(() => _ratio = value),
          ),
          Text('Release: $releaseLabel ms', style: theme.textTheme.labelLarge),
          Slider(
            value: _release,
            min: 10,
            max: 300,
            divisions: 29,
            label: '$releaseLabel ms',
            onChanged: (value) => setState(() => _release = value),
          ),
          Text(
            'Higher ratios and lower thresholds reduce more sibilance; release '
            'controls how quickly gain recovers.',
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
                : _applyDeEsser,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.graphic_eq),
            label: const Text('Apply De-esser'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'De-essed WAV', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
