import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/wav_tools.dart';

class WavDitherScreen extends StatefulWidget {
  const WavDitherScreen({super.key});

  @override
  State<WavDitherScreen> createState() => _WavDitherScreenState();
}

class _WavDitherScreenState extends State<WavDitherScreen> {
  File? _selectedFile;
  WavInfo? _info;
  File? _resultFile;
  int _targetBits = 16;
  double _amount = 1.0;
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

  Future<void> _applyDither() async {
    final file = _selectedFile;
    if (file == null) return;
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final output = applyWavDither(
        bytes,
        targetBits: _targetBits,
        amount: _amount,
        random: math.Random(1337),
      );
      final result = await saveAudioOutput(output, 'dither', extension: 'wav');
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
      appBar: AppBar(title: const Text('WAV Dither')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Quantize PCM or IEEE float WAV audio to 8/16/24/32-bit PCM with '
            'triangular PDF dither to reduce quantization distortion.',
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
          DropdownButtonFormField<int>(
            initialValue: _targetBits,
            decoration: const InputDecoration(
              labelText: 'Target bit depth',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 8, child: Text('8-bit PCM')),
              DropdownMenuItem(value: 16, child: Text('16-bit PCM')),
              DropdownMenuItem(value: 24, child: Text('24-bit PCM')),
              DropdownMenuItem(value: 32, child: Text('32-bit PCM')),
            ],
            onChanged: (value) {
              setState(() {
                _targetBits = value ?? 16;
                _error = '';
              });
            },
          ),
          const SizedBox(height: 12),
          Text(
            'Amount: ${_amount.toStringAsFixed(2)} LSB',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _amount,
            min: 0,
            max: 2,
            divisions: 20,
            label: _amount.toStringAsFixed(2),
            onChanged: (value) => setState(() {
              _amount = value;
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
                : _applyDither,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.scatter_plot),
            label: const Text('Apply Dither'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Dithered WAV', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
