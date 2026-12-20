import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/audio_time.dart';
import '../core/tools/wav_tools.dart';

class WavSilenceTrimmerScreen extends StatefulWidget {
  const WavSilenceTrimmerScreen({super.key});

  @override
  State<WavSilenceTrimmerScreen> createState() =>
      _WavSilenceTrimmerScreenState();
}

class _WavSilenceTrimmerScreenState extends State<WavSilenceTrimmerScreen> {
  final _thresholdController = TextEditingController(text: '-50');
  File? _selectedFile;
  WavInfo? _info;
  File? _resultFile;
  double _removedSeconds = 0;
  bool _isLoading = false;
  bool _isProcessing = false;
  String _error = '';

  @override
  void dispose() {
    _thresholdController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final file = await FileService.pickWav();
    if (file == null) return;
    setState(() {
      _isLoading = true;
      _error = '';
      _resultFile = null;
      _removedSeconds = 0;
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

  Future<void> _trim() async {
    final file = _selectedFile;
    if (file == null) return;
    final threshold = double.tryParse(_thresholdController.text.trim());
    if (threshold == null ||
        !threshold.isFinite ||
        threshold > 0 ||
        threshold < -120) {
      setState(() => _error = 'Enter a threshold between -120 and 0 dB.');
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final originalInfo = inspectWav(bytes);
      final output = trimWavSilence(bytes, thresholdDb: threshold);
      final outputInfo = inspectWav(output);
      final result = await saveAudioOutput(output, 'trimmed', extension: 'wav');
      if (!mounted) return;
      setState(() {
        _resultFile = result;
        _removedSeconds =
            originalInfo.durationSeconds - outputInfo.durationSeconds;
      });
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
      appBar: AppBar(title: const Text('WAV Silence Trimmer')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Remove leading and trailing silence from a PCM or IEEE float WAV '
            'file using a decibel threshold.',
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
          const SizedBox(height: 20),
          TextField(
            controller: _thresholdController,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            onChanged: (_) => setState(() => _error = ''),
            decoration: const InputDecoration(
              labelText: 'Silence threshold (dB)',
              helperText:
                  'Frames quieter than this level at the start and end are removed.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _error,
                style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
              ),
            ),
          FilledButton.icon(
            onPressed: _isProcessing || _selectedFile == null ? null : _trim,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.cleaning_services_outlined),
            label: const Text('Trim Silence'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            if (_removedSeconds > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Removed ${formatAudioDuration(_removedSeconds)} of silence',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            AudioOutputCard(title: 'Trimmed WAV', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
