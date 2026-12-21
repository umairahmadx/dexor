import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/wav_tools.dart';

class WavBitcrusherScreen extends StatefulWidget {
  const WavBitcrusherScreen({super.key});

  @override
  State<WavBitcrusherScreen> createState() => _WavBitcrusherScreenState();
}

class _WavBitcrusherScreenState extends State<WavBitcrusherScreen> {
  final _sampleHoldController = TextEditingController(text: '4');
  File? _selectedFile;
  WavInfo? _info;
  File? _resultFile;
  int _bits = 8;
  double _mix = 1.0;
  bool _isLoading = false;
  bool _isProcessing = false;
  String _error = '';

  @override
  void dispose() {
    _sampleHoldController.dispose();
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

  Future<void> _applyBitcrusher() async {
    final file = _selectedFile;
    if (file == null) return;
    final sampleHold = int.tryParse(_sampleHoldController.text.trim());
    if (sampleHold == null) {
      setState(() => _error = 'Enter a valid sample hold value.');
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final output = applyWavBitcrusher(
        bytes,
        bits: _bits,
        sampleHold: sampleHold,
        mix: _mix,
      );
      final result = await saveAudioOutput(
        output,
        'bitcrushed',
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
      appBar: AppBar(title: const Text('WAV Bitcrusher')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Add lo-fi digital distortion to PCM or IEEE float WAV audio by '
            'quantizing to a lower bit depth and holding samples.',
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
            isExpanded: true,
            initialValue: _bits,
            decoration: const InputDecoration(
              labelText: 'Bit depth',
              helperText: '1 = extreme crush, 16 = nearly transparent.',
              border: OutlineInputBorder(),
            ),
            items: [
              for (var bits = 1; bits <= 16; bits++)
                DropdownMenuItem(value: bits, child: Text('$bits-bit')),
            ],
            onChanged: (value) {
              setState(() {
                _bits = value ?? 8;
                _error = '';
              });
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _sampleHoldController,
            keyboardType: TextInputType.number,
            onChanged: (_) {
              if (_error.isNotEmpty) setState(() => _error = '');
            },
            decoration: const InputDecoration(
              labelText: 'Sample hold',
              helperText: '1–64 frames; higher values reduce sample rate.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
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
                : _applyBitcrusher,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_fix_high),
            label: const Text('Apply Bitcrusher'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Bitcrushed WAV', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
