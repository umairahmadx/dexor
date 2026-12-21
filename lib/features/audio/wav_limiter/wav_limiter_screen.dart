import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/wav_tools.dart';

class WavLimiterScreen extends StatefulWidget {
  const WavLimiterScreen({super.key});

  @override
  State<WavLimiterScreen> createState() => _WavLimiterScreenState();
}

class _WavLimiterScreenState extends State<WavLimiterScreen> {
  final _ceilingController = TextEditingController(text: '-1');
  final _releaseController = TextEditingController(text: '50');
  File? _selectedFile;
  WavInfo? _info;
  File? _resultFile;
  bool _isLoading = false;
  bool _isProcessing = false;
  String _error = '';

  @override
  void dispose() {
    _ceilingController.dispose();
    _releaseController.dispose();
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

  Future<void> _applyLimiter() async {
    final file = _selectedFile;
    if (file == null) return;
    final ceiling = double.tryParse(_ceilingController.text.trim());
    final release = double.tryParse(_releaseController.text.trim());
    if (ceiling == null || release == null) {
      setState(
        () => _error = 'Enter valid numeric ceiling and release values.',
      );
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final output = applyWavLimiter(
        bytes,
        ceilingDb: ceiling,
        releaseMs: release,
      );
      final result = await saveAudioOutput(output, 'limited', extension: 'wav');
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
      appBar: AppBar(title: const Text('WAV Limiter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Brickwall peak-limit PCM or IEEE float WAV audio below a dB '
            'ceiling with instant attack and smooth exponential release.',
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
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ceilingController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  onChanged: (_) {
                    if (_error.isNotEmpty) setState(() => _error = '');
                  },
                  decoration: const InputDecoration(
                    labelText: 'Ceiling (dB)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _releaseController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) {
                    if (_error.isNotEmpty) setState(() => _error = '');
                  },
                  decoration: const InputDecoration(
                    labelText: 'Release (ms)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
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
                : _applyLimiter,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_fix_high),
            label: const Text('Apply Limiter'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Limited WAV', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
