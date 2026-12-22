import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/wav_tools.dart';

class WavReverseReverbScreen extends StatefulWidget {
  const WavReverseReverbScreen({super.key});

  @override
  State<WavReverseReverbScreen> createState() => _WavReverseReverbScreenState();
}

class _WavReverseReverbScreenState extends State<WavReverseReverbScreen> {
  File? _selectedFile;
  WavInfo? _info;
  File? _resultFile;
  double _roomSize = 0.75;
  double _damping = 0.4;
  double _mix = 0.35;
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

  Future<void> _applyReverseReverb() async {
    final file = _selectedFile;
    if (file == null) return;
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final output = applyWavReverseReverb(
        bytes,
        roomSize: _roomSize,
        damping: _damping,
        mix: _mix,
      );
      final result = await saveAudioOutput(
        output,
        'reverse_reverb',
        extension: 'wav',
      );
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
      appBar: AppBar(title: const Text('WAV Reverse Reverb')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Reverse the audio, apply an algorithmic reverb, and reverse it '
            'again so the reverberant tail swells before each sound.',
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
            'Room size: ${(_roomSize * 100).round()}%',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _roomSize,
            min: 0,
            max: 0.95,
            divisions: 19,
            label: '${(_roomSize * 100).round()}%',
            onChanged: (value) => setState(() {
              _roomSize = value;
              _error = '';
            }),
          ),
          Text(
            'Damping: ${(_damping * 100).round()}%',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _damping,
            min: 0,
            max: 1,
            divisions: 20,
            label: '${(_damping * 100).round()}%',
            onChanged: (value) => setState(() {
              _damping = value;
              _error = '';
            }),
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
            onChanged: (value) => setState(() {
              _mix = value;
              _error = '';
            }),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
            ),
          ],
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _isProcessing || _selectedFile == null
                ? null
                : _applyReverseReverb,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.replay),
            label: const Text('Apply Reverse Reverb'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Reverse-reverb WAV', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
