import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/audio_time.dart';
import '../core/tools/wav_tools.dart';

class WavSplitterScreen extends StatefulWidget {
  const WavSplitterScreen({super.key});

  @override
  State<WavSplitterScreen> createState() => _WavSplitterScreenState();
}

class _WavSplitterScreenState extends State<WavSplitterScreen> {
  final _segmentController = TextEditingController(text: '60');
  File? _selectedFile;
  WavInfo? _info;
  File? _resultFile;
  int _partCount = 0;
  bool _isLoading = false;
  bool _isProcessing = false;
  String _error = '';

  @override
  void dispose() {
    _segmentController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final file = await FileService.pickWav();
    if (file == null) return;
    setState(() {
      _isLoading = true;
      _error = '';
      _resultFile = null;
      _partCount = 0;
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

  Future<void> _split() async {
    final file = _selectedFile;
    if (file == null) return;
    final double segmentSeconds;
    try {
      segmentSeconds = parseAudioTime(_segmentController.text);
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
      final parts = splitWav(bytes, segmentSeconds: segmentSeconds);
      final name = file.path.split(RegExp(r'[\\/]')).last;
      final stem = name.replaceFirst(
        RegExp(r'\.wav$', caseSensitive: false),
        '',
      );
      final archive = Archive();
      for (var index = 0; index < parts.length; index++) {
        final suffix = (index + 1).toString().padLeft(2, '0');
        archive.addFile(
          ArchiveFile.bytes('${stem}_part_$suffix.wav', parts[index]),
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
      appBar: AppBar(title: const Text('WAV Splitter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Split a PCM or IEEE float WAV file into equal-length segments '
            'and save them as a ZIP archive.',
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
                        '${info.channelLabel}',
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
            label: const Text('Split WAV'),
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
