import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/mp3_id3_tools.dart';
import '../core/tools/mp3_tools.dart';

class Mp3TagEditorScreen extends StatefulWidget {
  const Mp3TagEditorScreen({super.key});

  @override
  State<Mp3TagEditorScreen> createState() => _Mp3TagEditorScreenState();
}

class _Mp3TagEditorScreenState extends State<Mp3TagEditorScreen> {
  final _titleController = TextEditingController();
  final _artistController = TextEditingController();
  final _albumController = TextEditingController();
  final _albumArtistController = TextEditingController();
  final _composerController = TextEditingController();
  final _genreController = TextEditingController();
  final _yearController = TextEditingController();
  final _trackController = TextEditingController();
  final _commentController = TextEditingController();

  File? _selectedFile;
  Mp3AudioInfo? _info;
  int _coverSize = 0;
  File? _resultFile;
  bool _isLoading = false;
  bool _isProcessing = false;
  String _error = '';

  @override
  void dispose() {
    _titleController.dispose();
    _artistController.dispose();
    _albumController.dispose();
    _albumArtistController.dispose();
    _composerController.dispose();
    _genreController.dispose();
    _yearController.dispose();
    _trackController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final file = await FileService.pickAudio();
    if (file == null) return;
    setState(() {
      _isLoading = true;
      _error = '';
      _resultFile = null;
    });
    try {
      final bytes = await file.readAsBytes();
      final info = inspectMp3(bytes);
      final tags = readMp3Tags(bytes);
      if (!mounted) return;
      setState(() {
        _selectedFile = file;
        _info = info;
        _coverSize = tags.hasCover ? tags.coverBytes!.length : 0;
        _titleController.text = tags.title;
        _artistController.text = tags.artist;
        _albumController.text = tags.album;
        _albumArtistController.text = tags.albumArtist;
        _composerController.text = tags.composer;
        _genreController.text = tags.genre;
        _yearController.text = tags.year;
        _trackController.text = tags.track;
        _commentController.text = tags.comment;
      });
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveTags() async {
    final file = _selectedFile;
    if (file == null) return;
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final tags = Mp3TagData(
        title: _titleController.text,
        artist: _artistController.text,
        album: _albumController.text,
        albumArtist: _albumArtistController.text,
        composer: _composerController.text,
        genre: _genreController.text,
        year: _yearController.text,
        track: _trackController.text,
        comment: _commentController.text,
      );
      final output = writeMp3Tags(bytes, tags, keepExistingCover: true);
      final result = await saveAudioOutput(output, 'tagged');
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

  Widget _textField(
    TextEditingController controller,
    String label, {
    String? helper,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        onChanged: (_) {
          if (_error.isNotEmpty) setState(() => _error = '');
        },
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = _info;
    return Scaffold(
      appBar: AppBar(title: const Text('MP3 Tag Editor')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Edit ID3v2 title, artist, album, genre, track, year, and comment '
            'tags without re-encoding the audio. Existing cover art is kept.',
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
                      Text(
                        _coverSize > 0
                            ? 'Cover art: ${formatByteSize(_coverSize)}'
                            : 'Cover art: None',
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
                : const Icon(Icons.audio_file_outlined),
            label: Text(_selectedFile == null ? 'Pick MP3' : 'Change MP3'),
          ),
          const SizedBox(height: 20),
          _textField(_titleController, 'Title'),
          _textField(_artistController, 'Artist'),
          _textField(_albumController, 'Album'),
          _textField(_albumArtistController, 'Album artist'),
          _textField(_composerController, 'Composer'),
          _textField(_genreController, 'Genre'),
          _textField(_yearController, 'Year'),
          _textField(_trackController, 'Track number'),
          _textField(
            _commentController,
            'Comment',
            maxLines: 2,
            helper: 'Leave a field empty to remove that tag.',
          ),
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
                : _saveTags,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: const Text('Save Tags'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: 'Tagged MP3', file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
