import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/services/file_service.dart';
import '../core/tools/image_rotator.dart';

class ImageRotatorScreen extends StatefulWidget {
  const ImageRotatorScreen({super.key});

  @override
  State<ImageRotatorScreen> createState() => _ImageRotatorScreenState();
}

class _ImageRotatorScreenState extends State<ImageRotatorScreen> {
  File? _selectedFile;
  File? _resultFile;
  bool _isProcessing = false;
  double _degrees = 0;
  String _outputFormat = 'jpg';

  Future<void> _pickFile() async {
    final file = await FileService.pickImage();
    if (file != null) {
      setState(() {
        _selectedFile = file;
        _resultFile = null;
      });
    }
  }

  Future<void> _run(Future<File> Function() action) async {
    if (_selectedFile == null) return;
    setState(() => _isProcessing = true);
    try {
      final result = await action();
      if (mounted) {
        setState(() => _resultFile = result);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Saved: ${result.path}')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _rotate() => _run(
    () => ImageRotator.rotate(
      inputFile: _selectedFile!,
      degrees: _degrees,
      outputFormat: _outputFormat,
    ),
  );

  Future<void> _flip({required bool horizontal}) => _run(
    () => horizontal
        ? ImageRotator.flipHorizontal(
            _selectedFile!,
            outputFormat: _outputFormat,
          )
        : ImageRotator.flipVertical(
            _selectedFile!,
            outputFormat: _outputFormat,
          ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Image Rotator')),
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
                    Text('Selected File', style: theme.textTheme.labelMedium),
                    Text(_selectedFile!.path.split('/').last),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isProcessing ? null : _pickFile,
            icon: const Icon(Icons.image),
            label: const Text('Pick Image'),
          ),
          const SizedBox(height: 24),
          Text('Quick Actions', style: theme.textTheme.titleMedium),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => setState(() => _degrees = 90),
                icon: const Icon(Icons.rotate_right),
                label: const Text('90° CW'),
              ),
              OutlinedButton.icon(
                onPressed: () => setState(() => _degrees = -90),
                icon: const Icon(Icons.rotate_left),
                label: const Text('90° CCW'),
              ),
              OutlinedButton.icon(
                onPressed: () => setState(() => _degrees = 180),
                icon: const Icon(Icons.flip),
                label: const Text('180°'),
              ),
              OutlinedButton.icon(
                onPressed: _isProcessing || _selectedFile == null
                    ? null
                    : () => _flip(horizontal: true),
                icon: const Icon(Icons.swap_horiz),
                label: const Text('Flip H'),
              ),
              OutlinedButton.icon(
                onPressed: _isProcessing || _selectedFile == null
                    ? null
                    : () => _flip(horizontal: false),
                icon: const Icon(Icons.swap_vert),
                label: const Text('Flip V'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Custom Angle: ${_degrees.toInt()}°',
            style: theme.textTheme.titleMedium,
          ),
          Slider(
            value: _degrees,
            min: -360,
            max: 360,
            divisions: 72,
            label: '${_degrees.toInt()}°',
            onChanged: (v) => setState(() => _degrees = v),
          ),
          const SizedBox(height: 16),
          Text('Output Format', style: theme.textTheme.titleMedium),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'jpg', label: Text('JPG')),
              ButtonSegment(value: 'png', label: Text('PNG')),
            ],
            selected: {_outputFormat},
            onSelectionChanged: (v) => setState(() => _outputFormat = v.first),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _isProcessing || _selectedFile == null ? null : _rotate,
            child: _isProcessing
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Rotate'),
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
                      height: 180,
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
