import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/wav_tools.dart';

class WavVibratoScreen extends StatefulWidget {
  const WavVibratoScreen({super.key});

  @override
  State<WavVibratoScreen> createState() => _WavVibratoScreenState();
}

class _WavVibratoScreenState extends State<WavVibratoScreen> {
  File? _selectedFile;
  WavInfo? _info;
  File? _resultFile;
  double _rateHz = 5.0;
  double _depthMs = 3.0;
  double _mix = 0.7;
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

  Future<void> _applyVibrato() async {
    final file = _selectedFile;
    if (file == null) return;
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final output = applyWavVibrato(
        bytes,
        rateHz: _rateHz,
        depthMs: _depthMs,
        mix: _mix,
      );
      final result = await saveAudioOutput(output, 'vibrato', extension: 'wav');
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
      appBar: AppBar(title: const Text('WAV Vibrato')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Apply pitch wobble with a sinusoidal modulated delay line on PCM '
            'or float WAV audio while keeping the original sample format.',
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
                : const Icon(Icons.vibration),
            label: Text(_selectedFile == null ? 'Pick WAV' : 'Change WAV'),
          ),
          const SizedBox(height: 16),
          Text(
            'Rate: ${_rateHz.toStringAsFixed(1)} Hz',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _rateHz,
            min: 0.1,
            max: 12,
            divisions: 119,
            label: '${_rateHz.toStringAsFixed(1)} Hz',
            onChanged: (value) => setState(() => _rateHz = value),
          ),
          Text(
            'Depth: ${_depthMs.toStringAsFixed(1)} ms',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _depthMs,
            min: 0,
            max: 20,
            divisions: 40,
            label: '${_depthMs.toStringAsFixed(1)} ms',
            onChanged: (value) => setState(() => _depthMs = value),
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
                : _applyVibrato,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_fix_high),
            label: const Text('Apply Vibrato'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Vibrato WAV', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
