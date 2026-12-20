import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/mp3_tools.dart';

class Mp3TagRemoverScreen extends StatefulWidget {
  const Mp3TagRemoverScreen({super.key});

  @override
  State<Mp3TagRemoverScreen> createState() => _Mp3TagRemoverScreenState();
}

class _Mp3TagRemoverScreenState extends State<Mp3TagRemoverScreen> {
  File? _selectedFile;
  Mp3AudioInfo? _info;
  File? _resultFile;
  String _resultMessage = '';
  bool _isProcessing = false;
  String _error = '';

  Future<void> _pickFile() async {
    final file = await FileService.pickAudio();
    if (file == null) return;
    setState(() {
      _selectedFile = file;
      _resultFile = null;
      _resultMessage = '';
      _error = '';
    });
    try {
      final info = inspectMp3(await file.readAsBytes());
      if (!mounted) return;
      setState(() => _info = info);
    } on FormatException catch (error) {
      if (mounted) {
        setState(() {
          _info = null;
          _error = error.message;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _info = null;
          _error = 'Error: $error';
        });
      }
    }
  }

  Future<void> _removeTags() async {
    final file = _selectedFile;
    if (file == null) return;
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final cleaned = stripMp3Tags(bytes);
      final result = await saveAudioOutput(cleaned, 'notags');
      if (!mounted) return;
      setState(() {
        _resultFile = result;
        _resultMessage =
            'Removed ${bytes.length - cleaned.length} bytes of tag data';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved cleaned MP3: ${result.path}')),
      );
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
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
      appBar: AppBar(title: const Text('MP3 Tag Remover')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Strip ID3v2 and ID3v1 metadata from an MP3 file without '
            're-encoding the audio.',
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
                    Text('Selected MP3', style: theme.textTheme.labelMedium),
                    Text(_selectedFile!.path.split(RegExp(r'[\\/]')).last),
                    if (info != null) ...[
                      const SizedBox(height: 6),
                      Text('Duration: ${info.durationLabel}'),
                      Text(
                        'ID3v2 tag: ${info.hasId3v2 ? '${info.id3v2Size} bytes' : 'None'}',
                      ),
                      Text('ID3v1 tag: ${info.hasId3v1 ? 'Present' : 'None'}'),
                      Text(
                        '${info.bitrateLabel} · ${info.sampleRate} Hz · '
                        '${info.channels == 1 ? 'Mono' : 'Stereo'}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isProcessing ? null : _pickFile,
            icon: const Icon(Icons.audio_file_outlined),
            label: Text(_selectedFile == null ? 'Pick MP3' : 'Change MP3'),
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
            onPressed: _isProcessing || _selectedFile == null
                ? null
                : _removeTags,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.cleaning_services_outlined),
            label: const Text('Remove Tags'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            if (_resultMessage.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_resultMessage, style: theme.textTheme.bodySmall),
              ),
            AudioOutputCard(title: 'Cleaned MP3', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
