import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/mp3_tools.dart';

class Mp3SplitterScreen extends StatefulWidget {
  const Mp3SplitterScreen({super.key});

  @override
  State<Mp3SplitterScreen> createState() => _Mp3SplitterScreenState();
}

class _Mp3SplitterScreenState extends State<Mp3SplitterScreen> {
  final _segmentController = TextEditingController(text: '60');
  File? _selectedFile;
  Mp3AudioInfo? _info;
  File? _resultFile;
  int _partCount = 0;
  bool _isProcessing = false;
  String _error = '';

  @override
  void dispose() {
    _segmentController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final file = await FileService.pickAudio();
    if (file == null) return;
    setState(() {
      _selectedFile = file;
      _resultFile = null;
      _partCount = 0;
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

  Future<void> _split() async {
    final file = _selectedFile;
    if (file == null) return;
    final double segmentSeconds;
    try {
      segmentSeconds = parseMp3Time(_segmentController.text);
    } on FormatException catch (error) {
      setState(() => _error = error.message);
      return;
    }
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final parts = splitMp3(bytes, segmentSeconds: segmentSeconds);
      final name = file.path.split(RegExp(r'[\\/]')).last;
      final stem = name.replaceFirst(
        RegExp(r'\.mp3$', caseSensitive: false),
        '',
      );
      final archive = Archive();
      for (var index = 0; index < parts.length; index++) {
        final suffix = (index + 1).toString().padLeft(2, '0');
        archive.addFile(
          ArchiveFile.bytes('${stem}_part_$suffix.mp3', parts[index]),
        );
      }
      final zipBytes = ZipEncoder().encodeBytes(archive);
      final result = await saveAudioOutput(zipBytes, 'split', extension: 'zip');
      if (!mounted) return;
      setState(() {
        _resultFile = result;
        _partCount = parts.length;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved ${parts.length} part(s): ${result.path}'),
        ),
      );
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
      appBar: AppBar(title: const Text('MP3 Splitter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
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
          const SizedBox(height: 20),
          TextField(
            controller: _segmentController,
            keyboardType: TextInputType.datetime,
            onChanged: (_) => setState(() => _error = ''),
            decoration: const InputDecoration(
              labelText: 'Segment length',
              helperText: 'Seconds or mm:ss, e.g. 60 or 01:30',
              border: OutlineInputBorder(),
            ),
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
            onPressed: _isProcessing || _selectedFile == null ? null : _split,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.call_split),
            label: const Text('Split MP3'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(
              title: _partCount > 0
                  ? 'Split ZIP ($_partCount parts)'
                  : 'Split ZIP',
              file: _resultFile!,
            ),
          ],
        ],
      ),
    );
  }
}
