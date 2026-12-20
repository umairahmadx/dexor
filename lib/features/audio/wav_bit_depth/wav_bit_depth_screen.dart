import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/wav_tools.dart';

class WavBitDepthScreen extends StatefulWidget {
  const WavBitDepthScreen({super.key});

  @override
  State<WavBitDepthScreen> createState() => _WavBitDepthScreenState();
}

class _WavBitDepthScreenState extends State<WavBitDepthScreen> {
  File? _selectedFile;
  WavInfo? _info;
  File? _resultFile;
  WavSampleFormat _target = wavSampleFormats[1];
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
        for (final format in wavSampleFormats) {
          if (format.audioFormat == info.audioFormat &&
              format.bitsPerSample == info.bitsPerSample) {
            _target = format;
            break;
          }
        }
      });
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _convert() async {
    final file = _selectedFile;
    if (file == null) return;
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final output = convertWavBitDepth(
        bytes,
        audioFormat: _target.audioFormat,
        bitsPerSample: _target.bitsPerSample,
      );
      final result = await saveAudioOutput(
        output,
        'converted',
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
      appBar: AppBar(title: const Text('WAV Bit Depth Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert a WAV file between 8/16/24/32-bit PCM and 32/64-bit '
            'IEEE float sample formats while keeping channels and sample rate.',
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
          DropdownButtonFormField<WavSampleFormat>(
            initialValue: _target,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Target format',
              helperText:
                  'Samples are scaled and clamped to the target bit depth.',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final format in wavSampleFormats)
                DropdownMenuItem(value: format, child: Text(format.label)),
            ],
            onChanged: (value) {
              setState(() {
                _target = value ?? wavSampleFormats[1];
                _error = '';
              });
            },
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
            onPressed: _isProcessing || _selectedFile == null ? null : _convert,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync_alt),
            label: const Text('Convert Format'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Converted WAV', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
