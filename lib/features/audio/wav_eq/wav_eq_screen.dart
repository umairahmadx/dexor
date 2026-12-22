import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/wav_tools.dart';

class WavEqScreen extends StatefulWidget {
  const WavEqScreen({super.key});

  @override
  State<WavEqScreen> createState() => _WavEqScreenState();
}

class _WavEqScreenState extends State<WavEqScreen> {
  File? _selectedFile;
  WavInfo? _info;
  File? _resultFile;
  double _lowDb = 0;
  double _midDb = 0;
  double _highDb = 0;
  bool _isLoading = false;
  bool _isProcessing = false;
  String _error = '';

  String _formatDb(double value) {
    final prefix = value > 0 ? '+' : '';
    return '$prefix${value.toStringAsFixed(1)} dB';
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

  Future<void> _applyEq() async {
    final file = _selectedFile;
    if (file == null) return;
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final output = applyWavEq(
        bytes,
        lowDb: _lowDb,
        midDb: _midDb,
        highDb: _highDb,
      );
      final result = await saveAudioOutput(output, 'eq', extension: 'wav');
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
      appBar: AppBar(title: const Text('WAV 3-Band EQ')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Boost or cut low, mid, and high bands with a simple three-band '
            'equalizer on PCM or float WAV audio.',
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
                : const Icon(Icons.equalizer),
            label: Text(_selectedFile == null ? 'Pick WAV' : 'Change WAV'),
          ),
          const SizedBox(height: 16),
          Text('Low: ${_formatDb(_lowDb)}', style: theme.textTheme.labelLarge),
          Slider(
            value: _lowDb,
            min: -24,
            max: 24,
            divisions: 48,
            label: _formatDb(_lowDb),
            onChanged: (value) => setState(() => _lowDb = value),
          ),
          Text('Mid: ${_formatDb(_midDb)}', style: theme.textTheme.labelLarge),
          Slider(
            value: _midDb,
            min: -24,
            max: 24,
            divisions: 48,
            label: _formatDb(_midDb),
            onChanged: (value) => setState(() => _midDb = value),
          ),
          Text(
            'High: ${_formatDb(_highDb)}',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _highDb,
            min: -24,
            max: 24,
            divisions: 48,
            label: _formatDb(_highDb),
            onChanged: (value) => setState(() => _highDb = value),
          ),
          Text(
            'Low band below 250 Hz · High band above 4 kHz.',
            style: theme.textTheme.bodySmall,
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
            onPressed: _isProcessing || _selectedFile == null ? null : _applyEq,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_fix_high),
            label: const Text('Apply EQ'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Equalized WAV', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
