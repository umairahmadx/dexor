import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

import '../../../core/services/file_service.dart';
import '../core/tools/image_collage.dart';

class ImageCollageScreen extends StatefulWidget {
  const ImageCollageScreen({super.key});

  @override
  State<ImageCollageScreen> createState() => _ImageCollageScreenState();
}

class _ImageCollageScreenState extends State<ImageCollageScreen> {
  List<File> _selectedFiles = const [];
  File? _resultFile;
  bool _isProcessing = false;
  int _columns = 2;
  double _spacing = 16;
  String _background = 'white';
  String _outputFormat = 'jpg';

  Future<void> _pickFiles() async {
    final files = await FileService.pickImages();
    if (files.isEmpty) return;
    setState(() {
      _selectedFiles = files;
      _resultFile = null;
    });
  }

  img.Color _backgroundColor() {
    return switch (_background) {
      'black' => img.ColorRgb8(0, 0, 0),
      'gray' => img.ColorRgb8(128, 128, 128),
      _ => img.ColorRgb8(255, 255, 255),
    };
  }

  Future<void> _build() async {
    if (_selectedFiles.isEmpty) return;
    setState(() => _isProcessing = true);
    try {
      final result = await ImageCollage.buildFile(
        _selectedFiles,
        columns: _columns,
        spacing: _spacing.round(),
        background: _backgroundColor(),
        outputFormat: _outputFormat,
      );
      if (!mounted) return;
      setState(() => _resultFile = result);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Saved: ${result.path}')));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $error')));
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Image Collage')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_selectedFiles.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${_selectedFiles.length} image(s) selected',
                      style: theme.textTheme.labelMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _selectedFiles
                          .map((file) => file.path.split('/').last)
                          .join(', '),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isProcessing ? null : _pickFiles,
            icon: const Icon(Icons.collections),
            label: const Text('Pick Images'),
          ),
          const SizedBox(height: 24),
          Text('Columns', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          DropdownButtonFormField<int>(
            initialValue: _columns,
            decoration: const InputDecoration(
              labelText: 'Grid columns',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 1, child: Text('1 column')),
              DropdownMenuItem(value: 2, child: Text('2 columns')),
              DropdownMenuItem(value: 3, child: Text('3 columns')),
              DropdownMenuItem(value: 4, child: Text('4 columns')),
            ],
            onChanged: (value) => setState(() => _columns = value ?? 2),
          ),
          const SizedBox(height: 16),
          Text(
            'Spacing: ${_spacing.round()} px',
            style: theme.textTheme.titleMedium,
          ),
          Slider(
            value: _spacing,
            min: 0,
            max: 80,
            divisions: 40,
            label: '${_spacing.round()} px',
            onChanged: (value) => setState(() => _spacing = value),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _background,
            decoration: const InputDecoration(
              labelText: 'Background',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'white', child: Text('White')),
              DropdownMenuItem(value: 'black', child: Text('Black')),
              DropdownMenuItem(value: 'gray', child: Text('Gray')),
            ],
            onChanged: (value) =>
                setState(() => _background = value ?? 'white'),
          ),
          const SizedBox(height: 16),
          Text('Output Format', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'jpg', label: Text('JPG')),
              ButtonSegment(value: 'png', label: Text('PNG')),
            ],
            selected: {_outputFormat},
            onSelectionChanged: (selection) =>
                setState(() => _outputFormat = selection.first),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _isProcessing || _selectedFiles.isEmpty ? null : _build,
            child: _isProcessing
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Build Collage'),
          ),
          if (_resultFile != null) ...[
            const SizedBox(height: 24),
            Text('Result', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Image.file(
                      _resultFile!,
                      height: 220,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 8),
                    Text(_resultFile!.path.split('/').last),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () => FileService.share(_resultFile!),
                          icon: const Icon(Icons.share),
                          label: const Text('Share'),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () => FileService.open(_resultFile!),
                          icon: const Icon(Icons.open_in_new),
                          label: const Text('Open'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
