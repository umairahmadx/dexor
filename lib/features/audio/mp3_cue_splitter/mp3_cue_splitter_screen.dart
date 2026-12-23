import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/mp3_cue_tools.dart';
import '../core/tools/mp3_tools.dart';

class Mp3CueSplitterScreen extends StatefulWidget {
  const Mp3CueSplitterScreen({super.key});

  @override
  State<Mp3CueSplitterScreen> createState() => _Mp3CueSplitterScreenState();
}

class _Mp3CueSplitterScreenState extends State<Mp3CueSplitterScreen> {
  final _cueController = TextEditingController(
    text:
        'REM GENRE Electronic\n'
        'PERFORMER "Album Artist"\n'
        'TITLE "Demo Album"\n'
        'FILE "album.mp3" MP3\n'
        '  TRACK 01 AUDIO\n'
        '    TITLE "First Track"\n'
        '    INDEX 01 00:00:00\n'
        '  TRACK 02 AUDIO\n'
        '    TITLE "Second Track"\n'
        '    INDEX 01 03:24:50',
  );
  File? _selectedFile;
  Mp3AudioInfo? _info;
  File? _resultFile;
  int _partCount = 0;
  bool _isLoading = false;
  bool _isProcessing = false;
  String _error = '';

  @override
  void dispose() {
    _cueController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final file = await FileService.pickAudio();
    if (file == null) return;
    setState(() {
      _isLoading = true;
      _resultFile = null;
      _partCount = 0;
      _error = '';
    });
    try {
      final info = inspectMp3(await file.readAsBytes());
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
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final tracks = splitMp3ByCue(bytes, _cueController.text);
      final cue = parseCueSheet(_cueController.text);
      final name = file.path.split(RegExp(r'[\\/]')).last;
      final stem = name.replaceFirst(
        RegExp(r'\.mp3$', caseSensitive: false),
        '',
      );
      final archive = Archive();
      for (var index = 0; index < tracks.length; index++) {
        final track = cue.tracks[index];
        final number = track.number.toString().padLeft(2, '0');
        final safeTitle =
            (track.title.isEmpty
                    ? 'track_$number'
                    : track.title
                          .replaceAll(RegExp(r'[^A-Za-z0-9 _-]+'), '')
                          .trim())
                .replaceAll(RegExp(r'\s+'), '_');
        archive.addFile(
          ArchiveFile.bytes(
            '${stem}_${number}_${safeTitle.isEmpty ? 'track' : safeTitle}.mp3',
            tracks[index],
          ),
        );
      }
      final zipBytes = ZipEncoder().encodeBytes(archive);
      final result = await saveAudioOutput(
        zipBytes,
        'cue_split',
        extension: 'zip',
      );
      if (!mounted) return;
      setState(() {
        _resultFile = result;
        _partCount = tracks.length;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved ${tracks.length} track(s): ${result.path}'),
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
      appBar: AppBar(title: const Text('MP3 CUE Splitter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Split a single MP3 album image into tagged tracks using CUE sheet '
            'INDEX 01 times, then download the tracks as a ZIP archive.',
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
            onPressed: _isLoading ? null : _pickFile,
            icon: _isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.queue_music),
            label: Text(_selectedFile == null ? 'Pick MP3' : 'Change MP3'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _cueController,
            minLines: 8,
            maxLines: 16,
            onChanged: (_) => setState(() => _error = ''),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'CUE sheet',
              helperText:
                  'Standard CUE with TRACK and INDEX 01 MM:SS:FF lines.',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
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
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isProcessing || _selectedFile == null ? null : _split,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.call_split),
            label: const Text('Split by CUE'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(
              title: 'Split tracks ZIP ($_partCount track(s))',
              file: _resultFile!,
            ),
          ],
        ],
      ),
    );
  }
}
