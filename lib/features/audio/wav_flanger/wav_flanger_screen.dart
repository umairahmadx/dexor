import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/wav_tools.dart';

class WavFlangerScreen extends StatefulWidget {
  const WavFlangerScreen({super.key});

  @override
  State<WavFlangerScreen> createState() => _WavFlangerScreenState();
}

class _WavFlangerScreenState extends State<WavFlangerScreen> {
  final _rateController = TextEditingController(text: '0.5');
  final _depthController = TextEditingController(text: '2');
  final _delayController = TextEditingController(text: '3');
  File? _selectedFile;
  WavInfo? _info;
  File? _resultFile;
  double _feedback = 0.5;
  double _mix = 0.5;
  bool _isLoading = false;
  bool _isProcessing = false;
  String _error = '';

  @override
  void dispose() {
    _rateController.dispose();
    _depthController.dispose();
    _delayController.dispose();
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

  Future<void> _applyFlanger() async {
    final file = _selectedFile;
    if (file == null) return;
    final rate = double.tryParse(_rateController.text.trim());
    final depth = double.tryParse(_depthController.text.trim());
    final delay = double.tryParse(_delayController.text.trim());
    if (rate == null || depth == null || delay == null) {
      setState(() => _error = 'Enter valid numeric rate, depth, and delay.');
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final output = applyWavFlanger(
        bytes,
        rateHz: rate,
        depthMs: depth,
        delayMs: delay,
        feedback: _feedback,
        mix: _mix,
      );
      final result = await saveAudioOutput(output, 'flanged', extension: 'wav');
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
      appBar: AppBar(title: const Text('WAV Flanger')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Add a sweeping comb-filter flanger to PCM or IEEE float WAV audio '
            'with modulated delay, feedback, and wet/dry mix.',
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
                  controller: _rateController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) {
                    if (_error.isNotEmpty) setState(() => _error = '');
                  },
                  decoration: const InputDecoration(
                    labelText: 'Rate (Hz)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _depthController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) {
                    if (_error.isNotEmpty) setState(() => _error = '');
                  },
                  decoration: const InputDecoration(
                    labelText: 'Depth (ms)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _delayController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) {
              if (_error.isNotEmpty) setState(() => _error = '');
            },
            decoration: const InputDecoration(
              labelText: 'Delay (ms)',
              helperText: 'Base delay 0–50 ms, depth up to ±20 ms.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Feedback: ${(_feedback * 100).round()}%',
            style: theme.textTheme.labelLarge,
          ),
          Slider(
            value: _feedback,
            min: -0.9,
            max: 0.9,
            divisions: 18,
            label: '${(_feedback * 100).round()}%',
            onChanged: (value) => setState(() => _feedback = value),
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
                : _applyFlanger,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_fix_high),
            label: const Text('Apply Flanger'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Flanged WAV', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
