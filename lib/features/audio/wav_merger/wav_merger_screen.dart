import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/wav_tools.dart';

class WavMergerScreen extends StatefulWidget {
  const WavMergerScreen({super.key});

  @override
  State<WavMergerScreen> createState() => _WavMergerScreenState();
}

class _WavMergerScreenState extends State<WavMergerScreen> {
  List<File> _files = const [];
  File? _resultFile;
  bool _isProcessing = false;
  String _error = '';

  Future<void> _pickFiles() async {
    final picked = await FileService.pickWavs();
    if (picked.isEmpty) return;
    setState(() {
      _files = picked;
      _resultFile = null;
      _error = '';
    });
  }

  void _removeFile(int index) {
    setState(() {
      _files = [..._files]..removeAt(index);
      _resultFile = null;
      _error = '';
    });
  }

  Future<void> _merge() async {
    if (_files.length < 2) {
      setState(() => _error = 'Select at least two WAV files to merge.');
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final inputs = <Uint8List>[];
      for (final file in _files) {
        inputs.add(await file.readAsBytes());
      }
      final output = mergeWavs(inputs);
      final result = await saveAudioOutput(output, 'merged', extension: 'wav');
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
    return Scaffold(
      appBar: AppBar(title: const Text('WAV Merger')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Join PCM or IEEE float WAV files in the selected order. All files '
            'must share the same sample rate, channels, bit depth, and encoding.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isProcessing ? null : _pickFiles,
            icon: const Icon(Icons.queue_music),
            label: Text(_files.isEmpty ? 'Pick WAV files' : 'Change WAV files'),
          ),
          if (_files.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Selected WAV files (${_files.length})',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Files are merged in the order shown.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            for (var index = 0; index < _files.length; index++)
              Card(
                child: ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    radius: 14,
                    child: Text('${index + 1}'),
                  ),
                  title: Text(_files[index].path.split(RegExp(r'[\\/]')).last),
                  trailing: IconButton(
                    tooltip: 'Remove',
                    onPressed: _isProcessing ? null : () => _removeFile(index),
                    icon: const Icon(Icons.close),
                  ),
                ),
              ),
          ],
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
            onPressed: _isProcessing || _files.length < 2 ? null : _merge,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.merge),
            label: const Text('Merge WAVs'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Merged result', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
