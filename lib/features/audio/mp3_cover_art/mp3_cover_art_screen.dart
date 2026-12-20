import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/audio_helpers.dart';
import '../core/tools/mp3_id3_tools.dart';
import '../core/tools/mp3_tools.dart';

class Mp3CoverArtScreen extends StatefulWidget {
  const Mp3CoverArtScreen({super.key});

  @override
  State<Mp3CoverArtScreen> createState() => _Mp3CoverArtScreenState();
}

class _Mp3CoverArtScreenState extends State<Mp3CoverArtScreen> {
  File? _selectedFile;
  Mp3AudioInfo? _info;
  Mp3CoverArt? _cover;
  File? _coverImageFile;
  Uint8List? _coverImageBytes;
  String? _coverImageMime;
  File? _resultFile;
  String _resultTitle = 'Result';
  bool _isLoading = false;
  bool _isProcessing = false;
  String _error = '';

  String _fileName(File file) => file.path.split(RegExp(r'[\\/]')).last;

  String _extensionForMime(String mime) => switch (mime.toLowerCase()) {
    'image/png' => 'png',
    'image/jpeg' || 'image/jpg' => 'jpg',
    'image/gif' => 'gif',
    'image/webp' => 'webp',
    'image/bmp' => 'bmp',
    _ => 'jpg',
  };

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
      final cover = extractMp3CoverArt(bytes);
      if (!mounted) return;
      setState(() {
        _selectedFile = file;
        _info = info;
        _cover = cover;
      });
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickCoverImage() async {
    final file = await FileService.pickImage();
    if (file == null) return;
    try {
      final bytes = await file.readAsBytes();
      final mime = detectImageMimeType(bytes);
      if (mime == null) {
        if (mounted) {
          setState(
            () => _error =
                'Unsupported image format. Choose a JPEG, PNG, GIF, WebP, or BMP image.',
          );
        }
        return;
      }
      if (!mounted) return;
      setState(() {
        _coverImageFile = file;
        _coverImageBytes = bytes;
        _coverImageMime = mime;
        _error = '';
        _resultFile = null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    }
  }

  Future<void> _extractCover() async {
    final cover = _cover;
    if (cover == null) return;
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final result = await saveAudioOutput(
        cover.bytes,
        'cover',
        extension: _extensionForMime(cover.mimeType),
      );
      if (!mounted) return;
      setState(() {
        _resultFile = result;
        _resultTitle = 'Extracted cover';
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Saved cover: ${result.path}')));
    } catch (error) {
      if (mounted) setState(() => _error = 'Error: $error');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _embedCover() async {
    final file = _selectedFile;
    final imageBytes = _coverImageBytes;
    final mime = _coverImageMime;
    if (file == null || imageBytes == null || mime == null) return;
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final output = embedMp3CoverArt(bytes, imageBytes, mimeType: mime);
      final result = await saveAudioOutput(output, 'withcover');
      if (!mounted) return;
      setState(() {
        _resultFile = result;
        _resultTitle = 'MP3 with cover';
        _cover = Mp3CoverArt(
          bytes: Uint8List.fromList(imageBytes),
          mimeType: mime,
          description: '',
          pictureType: 3,
        );
      });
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

  Future<void> _removeCover() async {
    final file = _selectedFile;
    if (file == null) return;
    setState(() {
      _isProcessing = true;
      _error = '';
    });
    try {
      final bytes = await file.readAsBytes();
      final output = removeMp3CoverArt(bytes);
      final result = await saveAudioOutput(output, 'nocover');
      if (!mounted) return;
      setState(() {
        _resultFile = result;
        _resultTitle = 'MP3 without cover';
        _cover = null;
      });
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

  Widget _preview(Uint8List bytes) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.memory(
        bytes,
        height: 160,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => const SizedBox(
          height: 96,
          child: Center(child: Icon(Icons.broken_image_outlined, size: 40)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = _info;
    final cover = _cover;
    final coverImageBytes = _coverImageBytes;
    return Scaffold(
      appBar: AppBar(title: const Text('MP3 Cover Art')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'View, extract, embed, or remove ID3v2 cover art without '
            're-encoding the MP3 audio.',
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
                    Text(_fileName(_selectedFile!)),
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
                : const Icon(Icons.audio_file_outlined),
            label: Text(_selectedFile == null ? 'Pick MP3' : 'Change MP3'),
          ),
          if (_selectedFile != null) ...[
            const SizedBox(height: 20),
            Text('Current cover art', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            if (cover != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(child: _preview(cover.bytes)),
                      const SizedBox(height: 8),
                      Text(
                        '${cover.mimeType} · ${formatByteSize(cover.bytes.length)}',
                        style: theme.textTheme.bodySmall,
                      ),
                      if (cover.description.isNotEmpty)
                        Text(
                          'Description: ${cover.description}',
                          style: theme.textTheme.bodySmall,
                        ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: _isProcessing ? null : _extractCover,
                            icon: const Icon(Icons.save_alt),
                            label: const Text('Extract Cover'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _isProcessing ? null : _removeCover,
                            icon: const Icon(Icons.hide_image_outlined),
                            label: const Text('Remove Cover'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              )
            else
              Text(
                'No cover art found in this MP3.',
                style: theme.textTheme.bodySmall,
              ),
          ],
          const SizedBox(height: 20),
          Text('Replace cover art', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _isProcessing ? null : _pickCoverImage,
            icon: const Icon(Icons.image_outlined),
            label: Text(
              _coverImageFile == null
                  ? 'Pick Cover Image'
                  : 'Change Cover Image',
            ),
          ),
          if (coverImageBytes != null) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'New cover: ${_fileName(_coverImageFile!)}',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Center(child: _preview(coverImageBytes)),
                    const SizedBox(height: 8),
                    Text(
                      '${_coverImageMime ?? ''} · ${formatByteSize(coverImageBytes.length)}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed:
                _isProcessing ||
                    _selectedFile == null ||
                    coverImageBytes == null
                ? null
                : _embedCover,
            icon: _isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.album),
            label: const Text('Embed Cover'),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _error,
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.red),
            ),
          ],
          if (_resultFile != null) ...[
            const SizedBox(height: 16),
            AudioOutputCard(title: _resultTitle, file: _resultFile!),
          ],
        ],
      ),
    );
  }
}
