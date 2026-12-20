import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/mp3_tools.dart';

class Mp3MergerScreen extends StatefulWidget {
  const Mp3MergerScreen({super.key});

  @override
  State<Mp3MergerScreen> createState() => _Mp3MergerScreenState();
}

class _Mp3MergerScreenState extends State<Mp3MergerScreen> {
  List<File> _files = const [];
  File? _resultFile;
  bool _isProcessing = false;
  String _error = '';

  Future<void> _pickFiles() async {
    final picked = await FileService.pickAudios();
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
      setState(() => _error = 'Select at least two MP3 files to merge.');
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
      final output = mergeMp3(inputs);
      final result = await saveAudioOutput(output, 'merged');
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
      appBar: AppBar(title: const Text('MP3 Merger')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton.icon(
            onPressed: _isProcessing ? null : _pickFiles,
            icon: const Icon(Icons.library_music_outlined),
            label: Text(_files.isEmpty ? 'Pick MP3 files' : 'Change MP3 files'),
          ),
          if (_files.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Selected MP3 files (${_files.length})',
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
                : const Icon(Icons.playlist_add),
            label: const Text('Merge MP3s'),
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
