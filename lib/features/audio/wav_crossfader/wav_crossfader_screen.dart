import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/wav_tools.dart';

class WavCrossfaderScreen extends StatefulWidget {
  const WavCrossfaderScreen({super.key});

  @override
  State<WavCrossfaderScreen> createState() => _WavCrossfaderScreenState();
}

class _WavCrossfaderScreenState extends State<WavCrossfaderScreen> {
  final _durationController = TextEditingController(text: '1.0');
  File? _firstFile;
  WavInfo? _firstInfo;
  File? _secondFile;
  WavInfo? _secondInfo;
  File? _resultFile;
  bool _equalPower = true;
  bool _isLoadingFirst = false;
  bool _isLoadingSecond = false;
  bool _isProcessing = false;
  String _error = '';

  @override
  void dispose() {
    _durationController.dispose();
    super.dispose();
  }

  Future<void> _pickFile(bool first) async {
    final file = await FileService.pickWav();
    if (file == null) return;
    if (first) {
      setState(() {
        _isLoadingFirst = true;
        _error = '';
      });
    } else {
      setState(() {
        _isLoadingSecond = true;
        _error = '';
      });
    }
    try {
      final info = inspectWav(await file.readAsBytes());
      if (!mounted) return;
      setState(() {
        if (first) {
          _firstFile = file;
          _firstInfo = info;
        } else {
          _secondFile = file;
          _secondInfo = info;
        }
        _resultFile = null;
      });
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) {
        setState(() {
          if (first) {
            _isLoadingFirst = false;
          } else {
            _isLoadingSecond = false;
          }
        });
      }
    }
  }

  Future<void> _crossfade() async {
    final first = _firstFile;
    final second = _secondFile;
    if (first == null || second == null) return;
    final duration = double.tryParse(_durationController.text.trim());
    if (duration == null) {
      setState(() => _error = 'Enter crossfade duration in seconds.');
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final output = crossfadeWavs(
        await first.readAsBytes(),
        await second.readAsBytes(),
        crossfadeSeconds: duration,
        equalPower: _equalPower,
      );
      final result = await saveAudioOutput(
        output,
        'crossfade',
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

  Widget _selectedCard(String title, File? file, WavInfo? info) {
    if (file == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.labelMedium),
            Text(file.path.split(RegExp(r'[\\/]')).last),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('WAV Crossfader')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Crossfade two same-format WAV files with linear or equal-power '
            'mixing over a configurable overlap duration.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          _selectedCard('First WAV', _firstFile, _firstInfo),
          if (_firstFile != null) const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _isLoadingFirst || _isProcessing
                ? null
                : () => _pickFile(true),
            icon: _isLoadingFirst
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.graphic_eq),
            label: Text(
              _firstFile == null ? 'Pick first WAV' : 'Change first WAV',
            ),
          ),
          const SizedBox(height: 12),
          _selectedCard('Second WAV', _secondFile, _secondInfo),
          if (_secondFile != null) const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _isLoadingSecond || _isProcessing
                ? null
                : () => _pickFile(false),
            icon: _isLoadingSecond
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.graphic_eq),
            label: Text(
              _secondFile == null ? 'Pick second WAV' : 'Change second WAV',
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _durationController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) {
              if (_error.isNotEmpty) setState(() => _error = '');
            },
            decoration: const InputDecoration(
              labelText: 'Crossfade duration (seconds)',
              helperText: 'Clamped to the shorter clip length.',
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Equal-power crossfade'),
            subtitle: const Text(
              'Uses cosine/sine curves to keep loudness steady through the fade.',
            ),
            value: _equalPower,
            onChanged: (value) => setState(() => _equalPower = value),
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
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed:
                _isProcessing || _firstFile == null || _secondFile == null
                ? null
                : _crossfade,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.swap_horiz),
            label: const Text('Crossfade WAVs'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Crossfaded WAV', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
