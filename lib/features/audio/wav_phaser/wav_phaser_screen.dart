import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/wav_tools.dart';

class WavPhaserScreen extends StatefulWidget {
  const WavPhaserScreen({super.key});

  @override
  State<WavPhaserScreen> createState() => _WavPhaserScreenState();
}

class _WavPhaserScreenState extends State<WavPhaserScreen> {
  File? _selectedFile;
  WavInfo? _info;
  File? _resultFile;
  double _rateHz = 0.5;
  double _depth = 0.8;
  double _mix = 0.5;
  double _feedback = 0.4;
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

  Future<void> _applyPhaser() async {
    final file = _selectedFile;
    if (file == null) return;
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final output = applyWavPhaser(
        bytes,
        rateHz: _rateHz,
        depth: _depth,
        mix: _mix,
        feedback: _feedback,
      );
      final result = await saveAudioOutput(output, 'phaser', extension: 'wav');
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
    return Scaffold(
      appBar: AppBar(title: const Text('WAV Phaser')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Sweep a four-stage allpass filter bank with an LFO to create a '
            'classic swirling phaser effect on PCM or float WAV audio.',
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
                : const Icon(Icons.waves),
            label: Text(_selectedFile == null ? 'Pick WAV' : 'Change WAV'),
          ),
          const SizedBox(height: 16),
          Text(
            'Rate: ${_rateHz.toStringAsFixed(2)} Hz',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _rateHz,
            min: 0.05,
            max: 5,
            divisions: 99,
            label: '${_rateHz.toStringAsFixed(2)} Hz',
            onChanged: (value) => setState(() => _rateHz = value),
          ),
          Text(
            'Depth: ${(_depth * 100).round()}%',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _depth,
            min: 0,
            max: 1,
            divisions: 20,
            label: '${(_depth * 100).round()}%',
            onChanged: (value) => setState(() => _depth = value),
          ),
          Text(
            'Mix: ${(_mix * 100).round()}%',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _mix,
            min: 0,
            max: 1,
            divisions: 20,
            label: '${(_mix * 100).round()}%',
            onChanged: (value) => setState(() => _mix = value),
          ),
          Text(
            'Feedback: ${(_feedback * 100).round()}%',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _feedback,
            min: 0,
            max: 0.9,
            divisions: 18,
            label: '${(_feedback * 100).round()}%',
            onChanged: (value) => setState(() => _feedback = value),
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
            onPressed: _isProcessing || _selectedFile == null
                ? null
                : _applyPhaser,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_fix_high),
            label: const Text('Apply Phaser'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Phased WAV', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
