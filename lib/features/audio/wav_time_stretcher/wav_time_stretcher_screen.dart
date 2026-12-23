import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/wav_tools.dart';

class WavTimeStretcherScreen extends StatefulWidget {
  const WavTimeStretcherScreen({super.key});

  @override
  State<WavTimeStretcherScreen> createState() => _WavTimeStretcherScreenState();
}

class _WavTimeStretcherScreenState extends State<WavTimeStretcherScreen> {
  final _factorController = TextEditingController(text: '1.5');
  File? _selectedFile;
  WavInfo? _info;
  File? _resultFile;
  bool _isLoading = false;
  bool _isProcessing = false;
  String _error = '';

  @override
  void dispose() {
    _factorController.dispose();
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

  Future<void> _stretchAudio() async {
    final file = _selectedFile;
    if (file == null) return;
    final factor = double.tryParse(_factorController.text.trim());
    if (factor == null) {
      setState(() => _error = 'Stretch factor must be a number.');
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final output = stretchWavTime(bytes, factor: factor);
      final result = await saveAudioOutput(
        output,
        'stretched',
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
    final parsedFactor = double.tryParse(_factorController.text.trim());
    final percent = parsedFactor == null
        ? null
        : ((parsedFactor - 1) * 100).round();
    return Scaffold(
      appBar: AppBar(title: const Text('WAV Time Stretcher')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Change WAV duration without changing pitch using overlap-add '
            'time stretching. Factors above 1 lengthen audio; below 1 shorten it.',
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
            controller: _factorController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) {
              if (_error.isNotEmpty) setState(() => _error = '');
              setState(() {});
            },
            decoration: InputDecoration(
              labelText: 'Stretch factor',
              helperText: percent == null
                  ? 'Between 0.25 and 4. 1.5 = 50% longer.'
                  : 'Between 0.25 and 4. Output is ${percent >= 0 ? '+' : ''}$percent% duration.',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Pitch is preserved with WSOLA phase alignment; the output keeps '
            'the original sample rate, channels, and bit depth.',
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
                : _stretchAudio,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.graphic_eq),
            label: const Text('Stretch Audio'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Stretched WAV', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
